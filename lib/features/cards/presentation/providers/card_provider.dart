import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:vantedge/core/exceptions/api_exceptions.dart';
import 'package:vantedge/core/storage/secure_storage_service.dart';
import 'package:vantedge/features/auth/domain/entities/user_role.dart';
import 'package:vantedge/features/cards/data/models/card_enums.dart';
import '../../data/models/card_model.dart';
import '../../data/models/card_list_item.dart';
import '../../data/models/card_requests.dart';
import '../../data/repositories/card_repository.dart';
import '../../domain/exceptions/card_not_found_exception.dart';
import '../../domain/exceptions/card_operation_exception.dart';

class CardProvider extends ChangeNotifier {
  final CardRepository _repository;
  final SecureStorageService _storageService;
  final Logger _logger = Logger();

  List<CardListItem> _cards = [];
  CardModel? _selectedCard;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastRefresh;

  Timer? _autoRefreshTimer;
  static const Duration _autoRefreshInterval = Duration(minutes: 5);
  bool _autoRefreshEnabled = false;

  final Set<String> _activeRequests = {};

  CardProvider({
    required CardRepository repository,
    required SecureStorageService storageService,
  })  : _repository = repository,
        _storageService = storageService {
    _logger.i('CardProvider initialized');
  }

  List<CardListItem> get cards => List.unmodifiable(_cards);
  CardModel? get selectedCard => _selectedCard;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastRefresh => _lastRefresh;
  bool get hasCards => _cards.isNotEmpty;
  bool get hasError => _errorMessage != null;
  bool get autoRefreshEnabled => _autoRefreshEnabled;

  List<CardListItem> get activeCards =>
      _cards.where((c) => c.status == CardStatus.active).toList();
  List<CardListItem> get blockedCards =>
      _cards.where((c) => c.status == CardStatus.blocked).toList();

  Future<void> fetchMyCards() async {
    const requestId = 'fetchMyCards';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Fetching cards for current user');

      final roleString = await _storageService.getUserRole();
      final userData = await _storageService.getUserData();

      String? customerId;
      if (roleString != null) {
        final role = UserRole.fromString(roleString);
        if (!role.isStaff) {
          customerId = userData?['customerId'] as String?;
          if (customerId == null || customerId.isEmpty) {
            _setError('Unable to resolve your account. Please log in again.');
            _setLoading(false);
            return;
          }
        }
      }

      final fetchedCards = await _repository.getMyCards(customerId: customerId);
      _cards = fetchedCards;
      _lastRefresh = DateTime.now();
      _setLoading(false);

      _logger.i('Fetched ${fetchedCards.length} cards successfully');
      if (_autoRefreshEnabled) _startAutoRefresh();
    } on NetworkException catch (e) {
      _logger.e('Network error fetching cards: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized error fetching cards: ${e.message}');
      _setError('Session expired. Please login again.');
      _setLoading(false);
    } on TimeoutException catch (e) {
      _logger.e('Timeout error fetching cards: ${e.message}');
      _setError('Request timed out. Please try again.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error fetching cards: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error fetching cards: $e');
      _setError('Failed to load cards. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> fetchCardById(int id) async {
    final requestId = 'fetchCardById_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Fetching card details for ID: $id');
      final card = await _repository.getCardById(id);
      _selectedCard = card;
      _setLoading(false);

      _logger.i('Card details fetched successfully: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found: ${e.cardId}');
      _setError('Card not found. It may have been removed.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('Card operation error: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error fetching card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized accessing card $id: ${e.message}');
      _setError('You are not authorized to view this card.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error fetching card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error fetching card $id: $e');
      _setError('Failed to load card details.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> blockCard(int id, String reason) async {
    final requestId = 'blockCard_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Blocking card: $id (reason: $reason)');
      final updated = await _repository.blockCard(id, reason);
      _replaceCard(updated);
      _syncSelectedCard(updated);
      _setLoading(false);

      _logger.i('Card blocked successfully: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found when blocking: ${e.cardId}');
      _setError('Card not found. Please refresh the list.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('Cannot block card $id: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error blocking card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized blocking card $id: ${e.message}');
      _setError('You are not authorized to block this card.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error blocking card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error blocking card $id: $e');
      _setError('Failed to block card. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> unblockCard(int id) async {
    final requestId = 'unblockCard_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Unblocking card: $id');
      final updated = await _repository.unblockCard(id);
      _replaceCard(updated);
      _syncSelectedCard(updated);
      _setLoading(false);

      _logger.i('Card unblocked successfully: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found when unblocking: ${e.cardId}');
      _setError('Card not found. Please refresh the list.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('Cannot unblock card $id: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error unblocking card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized unblocking card $id: ${e.message}');
      _setError('You are not authorized to unblock this card.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error unblocking card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error unblocking card $id: $e');
      _setError('Failed to unblock card. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> activateCard(int id) async {
    final requestId = 'activateCard_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Activating card: $id');
      final updated = await _repository.activateCard(id);
      _replaceCard(updated);
      _syncSelectedCard(updated);
      _setLoading(false);

      _logger.i('Card activated successfully: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found when activating: ${e.cardId}');
      _setError('Card not found. Please refresh the list.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('Cannot activate card $id: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error activating card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized activating card $id: ${e.message}');
      _setError('You are not authorized to activate this card.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error activating card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error activating card $id: $e');
      _setError('Failed to activate card. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> updatePin(int id, CardPinUpdate request) async {
    final requestId = 'updatePin_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Updating PIN for card: $id');
      final updated = await _repository.updateCardPin(id, request);
      _replaceCard(updated);
      _syncSelectedCard(updated);
      _setLoading(false);

      _logger.i('Card PIN updated successfully: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found when updating PIN: ${e.cardId}');
      _setError('Card not found. Please refresh the list.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('PIN update rejected for card $id: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on BadRequestException catch (e) {
      _logger.w('PIN validation failed for card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error updating PIN for card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized updating PIN for card $id: ${e.message}');
      _setError('Session expired. Please login again.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error updating PIN for card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error updating PIN for card $id: $e');
      _setError('Failed to update PIN. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> updateLimit(int id, CardLimitUpdate request) async {
    final requestId = 'updateLimit_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Updating credit limit for card: $id → ${request.creditLimit}');
      final updated = await _repository.updateCardLimit(id, request);
      _replaceCard(updated);
      _syncSelectedCard(updated);
      _setLoading(false);

      _logger.i('Card limit updated successfully: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found when updating limit: ${e.cardId}');
      _setError('Card not found. Please refresh the list.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('Limit update rejected for card $id: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on BadRequestException catch (e) {
      _logger.w('Limit validation failed for card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error updating limit for card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized updating limit for card $id: ${e.message}');
      _setError('You are not authorized to update credit limits.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error updating limit for card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error updating limit for card $id: $e');
      _setError('Failed to update credit limit. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> issueCard(
    CardIssueRequest request, {
    void Function(CardModel issued)? onIssued,
  }) async {
    const requestId = 'issueCard';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Issuing ${request.cardType.toJson()} card');
      final issued = await _repository.issueCard(request);
      onIssued?.call(issued);
      _setLoading(false);
      await fetchMyCards();
    } on BadRequestException catch (e) {
      _logger.e('Validation error issuing card: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error issuing card: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized issuing card: ${e.message}');
      _setError('You are not authorized to issue cards.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error issuing card: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error issuing card: $e');
      _setError('Failed to issue card. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  Future<void> cancelCard(int id, String reason) async {
    final requestId = 'cancelCard_$id';
    if (_activeRequests.contains(requestId)) {
      _logger.d('Request already in progress: $requestId');
      return;
    }

    try {
      _activeRequests.add(requestId);
      _setLoading(true);
      _clearError();

      _logger.i('Cancelling card: $id (reason: $reason)');
      await _repository.cancelCard(id, reason);
      _cards = _cards.where((c) => c.id != id).toList();
      if (_selectedCard?.id == id) _selectedCard = null;
      _setLoading(false);

      _logger.i('Card cancelled and removed from list: $id');
    } on CardNotFoundException catch (e) {
      _logger.e('Card not found when cancelling: ${e.cardId}');
      _setError('Card not found. Please refresh the list.');
      _setLoading(false);
    } on CardOperationException catch (e) {
      _logger.e('Cannot cancel card $id: ${e.message}');
      _setError(e.getUserMessage());
      _setLoading(false);
    } on NetworkException catch (e) {
      _logger.e('Network error cancelling card $id: ${e.message}');
      _setError('No internet connection. Please check your network.');
      _setLoading(false);
    } on UnauthorizedException catch (e) {
      _logger.e('Unauthorized cancelling card $id: ${e.message}');
      _setError('You are not authorized to cancel cards.');
      _setLoading(false);
    } on ApiException catch (e) {
      _logger.e('API error cancelling card $id: ${e.message}');
      _setError(e.message);
      _setLoading(false);
    } catch (e) {
      _logger.e('Unexpected error cancelling card $id: $e');
      _setError('Failed to cancel card. Please try again.');
      _setLoading(false);
    } finally {
      _activeRequests.remove(requestId);
    }
  }

  void clearSelectedCard() {
    _logger.d('Clearing selected card');
    _selectedCard = null;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _logger.d('Clearing error message');
      _errorMessage = null;
      notifyListeners();
    }
  }

  void enableAutoRefresh() {
    if (!_autoRefreshEnabled) {
      _logger.i('Enabling card auto-refresh');
      _autoRefreshEnabled = true;
      _startAutoRefresh();
    }
  }

  void disableAutoRefresh() {
    if (_autoRefreshEnabled) {
      _logger.i('Disabling card auto-refresh');
      _autoRefreshEnabled = false;
      _stopAutoRefresh();
    }
  }

  void _startAutoRefresh() {
    _stopAutoRefresh();
    _autoRefreshTimer = Timer.periodic(_autoRefreshInterval, (_) {
      _logger.d('Card auto-refresh triggered');
      fetchMyCards();
    });
  }

  void _stopAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  void _replaceCard(CardModel updated) {
    final index = _cards.indexWhere((c) => c.id == updated.id);
    if (index == -1) return;
    _cards[index] = CardListItem(
      id: updated.id,
      maskedCardNumber: updated.maskedCardNumber,
      cardHolderName: updated.cardHolderName,
      cardType: updated.cardType,
      status: updated.status,
      expiryDate: updated.expiryDate,
      creditLimit: updated.creditLimit,
      availableLimit: updated.availableLimit,
      customerId: updated.customerId,
      accountNumber: updated.accountNumber,
      isInternational: updated.isInternational,
    );
  }

  void _syncSelectedCard(CardModel updated) {
    if (_selectedCard?.id == updated.id) {
      _selectedCard = updated;
    }
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  @override
  void dispose() {
    _logger.d('CardProvider disposed');
    _stopAutoRefresh();
    _activeRequests.clear();
    super.dispose();
  }
}


// import 'dart:async';

// import 'package:flutter/foundation.dart';
// import 'package:logger/logger.dart';
// import 'package:vantedge/core/exceptions/api_exceptions.dart';
// import 'package:vantedge/core/storage/secure_storage_service.dart';
// import 'package:vantedge/features/auth/domain/entities/user_role.dart';

// import '../../data/models/card_model.dart';
// import '../../data/models/card_list_item.dart';
// import '../../data/models/card_requests.dart';
// import '../../data/repositories/card_repository.dart';
// import '../../domain/exceptions/card_not_found_exception.dart';
// import '../../domain/exceptions/card_operation_exception.dart';

// // ─────────────────────────────────────────────────────────────────────────────
// // CardProvider
// //
// // Mirrors AccountProvider exactly:
// //   • ChangeNotifier with _setLoading / _setError / _clearError helpers
// //   • _activeRequests Set<String> for in-flight deduplication
// //   • Every mutating method updates _cards in-place (no full refetch) and
// //     calls _setLoading(false) in both the success path and every catch branch
// //   • dispose() cancels the auto-refresh timer and clears _activeRequests
// // ─────────────────────────────────────────────────────────────────────────────

// class CardProvider extends ChangeNotifier {
//   final CardRepository _repository;
//   final SecureStorageService _storageService;
//   final Logger _logger = Logger();

//   // ── State ────────────────────────────────────────────────────────────────

//   List<CardListItem> _cards = [];
//   CardModel? _selectedCard;
//   bool _isLoading = false;
//   String? _errorMessage;
//   DateTime? _lastRefresh;

//   // ── Auto-refresh (mirrors AccountProvider pattern exactly) ────────────────

//   Timer? _autoRefreshTimer;
//   static const Duration _autoRefreshInterval = Duration(minutes: 5);
//   bool _autoRefreshEnabled = false;

//   // ── In-flight request deduplication ──────────────────────────────────────

//   final Set<String> _activeRequests = {};

//   // ── Constructor ───────────────────────────────────────────────────────────

//   CardProvider({
//     required CardRepository repository,
//     required SecureStorageService storageService,
//   })  : _repository = repository,
//         _storageService = storageService {
//     _logger.i('CardProvider initialized');
//   }

//   // ── Getters ───────────────────────────────────────────────────────────────

//   /// Unmodifiable snapshot of the current card list.
//   List<CardListItem> get cards => List.unmodifiable(_cards);

//   /// The card whose detail screen is currently open.
//   CardModel? get selectedCard => _selectedCard;

//   bool get isLoading => _isLoading;

//   String? get errorMessage => _errorMessage;

//   DateTime? get lastRefresh => _lastRefresh;

//   bool get hasCards => _cards.isNotEmpty;

//   bool get hasError => _errorMessage != null;

//   bool get autoRefreshEnabled => _autoRefreshEnabled;

//   /// Cards whose status string is "ACTIVE".
//   List<CardListItem> get activeCards =>
//       _cards.where((c) => c.status == 'ACTIVE').toList();

//   /// Cards whose status string is "BLOCKED".
//   List<CardListItem> get blockedCards =>
//       _cards.where((c) => c.status == 'BLOCKED').toList();

//   // ── Read operations ───────────────────────────────────────────────────────

//   /// Loads cards for the currently logged-in user.
//   ///
//   /// Customers  →  `GET /api/cards/customer/{customerId}`
//   /// Staff      →  `GET /api/cards`
//   ///
//   /// Reads the user's role and customerId from [SecureStorageService] so the
//   /// caller does not need to pass them in — mirroring how AccountProvider
//   /// calls `getMyAccounts(customerId)` only after resolving the customer ID
//   /// from storage in AuthProvider's `_loadUserFromStorage`.
//   Future<void> fetchMyCards() async {
//     const requestId = 'fetchMyCards';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Fetching cards for current user');

//       // Resolve role and customerId from storage so the provider stays
//       // self-contained (the same pattern AuthProvider uses in _loadUserFromStorage).
//       final roleString = await _storageService.getUserRole();
//       final userData = await _storageService.getUserData();

//       String? customerId;
//       if (roleString != null) {
//         final role = UserRole.fromString(roleString);
//         if (!role.isStaff) {
//           // Customer: must scope to their own customerId
//           customerId = userData?['customerId'] as String?;
//           if (customerId == null || customerId.isEmpty) {
//             _setError('Unable to resolve your account. Please log in again.');
//             _setLoading(false);
//             return;
//           }
//         }
//         // Staff: customerId remains null → hits GET /api/cards (all cards)
//       }

//       final fetchedCards = await _repository.getMyCards(
//         customerId: customerId,
//       );

//       _cards = fetchedCards;
//       _lastRefresh = DateTime.now();
//       _setLoading(false);

//       _logger.i('Fetched ${fetchedCards.length} cards successfully');

//       if (_autoRefreshEnabled) {
//         _startAutoRefresh();
//       }
//     } on NetworkException catch (e) {
//       _logger.e('Network error fetching cards: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized error fetching cards: ${e.message}');
//       _setError('Session expired. Please login again.');
//       _setLoading(false);
//     } on TimeoutException catch (e) {
//       _logger.e('Timeout error fetching cards: ${e.message}');
//       _setError('Request timed out. Please try again.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error fetching cards: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error fetching cards: $e');
//       _setError('Failed to load cards. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Loads a single card by [id] into [selectedCard].
//   Future<void> fetchCardById(int id) async {
//     final requestId = 'fetchCardById_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Fetching card details for ID: $id');

//       final card = await _repository.getCardById(id);

//       _selectedCard = card;
//       _setLoading(false);

//       _logger.i('Card details fetched successfully: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found: ${e.cardId}');
//       _setError('Card not found. It may have been removed.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('Card operation error: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error fetching card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized accessing card $id: ${e.message}');
//       _setError('You are not authorized to view this card.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error fetching card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error fetching card $id: $e');
//       _setError('Failed to load card details.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   // ── Mutating operations ───────────────────────────────────────────────────
//   //
//   // Pattern (mirrors AccountProvider.freezeAccount / unfreezeAccount):
//   //   1. Guard with _activeRequests
//   //   2. _setLoading(true) + _clearError()
//   //   3. Call repository
//   //   4. Patch the in-memory list with _replaceCard() — no full refetch
//   //   5. If the patched card is currently selected, sync _selectedCard too
//   //   6. _setLoading(false) in success path
//   //   7. Typed catch blocks, each calling _setLoading(false)
//   //   8. finally: _activeRequests.remove

//   /// Blocks the card identified by [id]. Updates the card in the local list
//   /// and syncs [selectedCard] if it matches.
//   Future<void> blockCard(int id, String reason) async {
//     final requestId = 'blockCard_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Blocking card: $id (reason: $reason)');

//       final updated = await _repository.blockCard(id, reason);

//       _replaceCard(updated);
//       _syncSelectedCard(updated);
//       _setLoading(false);

//       _logger.i('Card blocked successfully: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found when blocking: ${e.cardId}');
//       _setError('Card not found. Please refresh the list.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('Cannot block card $id: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error blocking card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized blocking card $id: ${e.message}');
//       _setError('You are not authorized to block this card.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error blocking card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error blocking card $id: $e');
//       _setError('Failed to block card. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Unblocks the card identified by [id]. Updates the card in the local list
//   /// and syncs [selectedCard] if it matches.
//   Future<void> unblockCard(int id) async {
//     final requestId = 'unblockCard_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Unblocking card: $id');

//       final updated = await _repository.unblockCard(id);

//       _replaceCard(updated);
//       _syncSelectedCard(updated);
//       _setLoading(false);

//       _logger.i('Card unblocked successfully: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found when unblocking: ${e.cardId}');
//       _setError('Card not found. Please refresh the list.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('Cannot unblock card $id: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error unblocking card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized unblocking card $id: ${e.message}');
//       _setError('You are not authorized to unblock this card.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error unblocking card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error unblocking card $id: $e');
//       _setError('Failed to unblock card. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Activates the card identified by [id]. Updates the card in the local list
//   /// and syncs [selectedCard] if it matches.
//   Future<void> activateCard(int id) async {
//     final requestId = 'activateCard_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Activating card: $id');

//       final updated = await _repository.activateCard(id);

//       _replaceCard(updated);
//       _syncSelectedCard(updated);
//       _setLoading(false);

//       _logger.i('Card activated successfully: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found when activating: ${e.cardId}');
//       _setError('Card not found. Please refresh the list.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('Cannot activate card $id: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error activating card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized activating card $id: ${e.message}');
//       _setError('You are not authorized to activate this card.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error activating card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error activating card $id: $e');
//       _setError('Failed to activate card. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Updates the PIN on card [id]. The response DTO carries the updated card
//   /// model which is patched into the local list and [selectedCard].
//   ///
//   /// PIN validation (4 digits, old != new) must be performed in the UI layer
//   /// before calling this method.
//   Future<void> updatePin(int id, CardPinUpdate request) async {
//     final requestId = 'updatePin_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Updating PIN for card: $id');

//       final updated = await _repository.updateCardPin(id, request);

//       _replaceCard(updated);
//       _syncSelectedCard(updated);
//       _setLoading(false);

//       _logger.i('Card PIN updated successfully: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found when updating PIN: ${e.cardId}');
//       _setError('Card not found. Please refresh the list.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('PIN update rejected for card $id: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on BadRequestException catch (e) {
//       // Backend returns 400 for wrong old PIN or same new PIN
//       _logger.w('PIN validation failed for card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error updating PIN for card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized updating PIN for card $id: ${e.message}');
//       _setError('Session expired. Please login again.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error updating PIN for card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error updating PIN for card $id: $e');
//       _setError('Failed to update PIN. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Updates the credit limit on card [id].  Staff-only endpoint
//   /// (`PATCH /api/cards/{id}/limit`).
//   Future<void> updateLimit(int id, CardLimitUpdate request) async {
//     final requestId = 'updateLimit_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Updating credit limit for card: $id → ${request.creditLimit}');

//       final updated = await _repository.updateCardLimit(id, request);

//       _replaceCard(updated);
//       _syncSelectedCard(updated);
//       _setLoading(false);

//       _logger.i('Card limit updated successfully: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found when updating limit: ${e.cardId}');
//       _setError('Card not found. Please refresh the list.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('Limit update rejected for card $id: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on BadRequestException catch (e) {
//       // Backend returns 400 when new limit < outstanding balance
//       _logger.w('Limit validation failed for card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error updating limit for card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized updating limit for card $id: ${e.message}');
//       _setError('You are not authorized to update credit limits.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error updating limit for card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error updating limit for card $id: $e');
//       _setError('Failed to update credit limit. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Issues a new card (staff-only: `POST /api/cards`) and refreshes the
//   /// card list so the newly issued card appears immediately.
//   ///
//   /// Returns the issued [CardModel] (contains `temporaryPin`) via
//   /// [onIssued] callback so the UI can display the temporary PIN without
//   /// needing to read state after the async gap.
//   Future<void> issueCard(
//     CardIssueRequest request, {
//     void Function(CardModel issued)? onIssued,
//   }) async {
//     const requestId = 'issueCard';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i(
//         'Issuing ${request.cardType.toJson()} card for customer: '
//         '${request.customerId} on account: ${request.accountId}',
//       );

//       final issued = await _repository.issueCard(request);

//       _logger.i(
//         'Card issued successfully (ID: ${issued.id})'
//         '${issued.temporaryPin != null ? ' — temporary PIN present' : ''}',
//       );

//       // Notify caller with the full CardModel before triggering the list
//       // refresh so the UI can capture temporaryPin before it disappears.
//       onIssued?.call(issued);

//       // Refresh the list — a new card was added server-side.
//       // We do NOT call _setLoading(false) here; fetchMyCards() manages its
//       // own loading state internally. Set to false first so the UI briefly
//       // shows the issued confirmation before the list reload starts.
//       _setLoading(false);

//       await fetchMyCards();
//     } on BadRequestException catch (e) {
//       _logger.e('Validation error issuing card: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error issuing card: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized issuing card: ${e.message}');
//       _setError('You are not authorized to issue cards.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error issuing card: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error issuing card: $e');
//       _setError('Failed to issue card. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   /// Cancels (soft-deletes) the card identified by [id].
//   /// Removes it from the local list on success.
//   Future<void> cancelCard(int id, String reason) async {
//     final requestId = 'cancelCard_$id';

//     if (_activeRequests.contains(requestId)) {
//       _logger.d('Request already in progress: $requestId');
//       return;
//     }

//     try {
//       _activeRequests.add(requestId);
//       _setLoading(true);
//       _clearError();

//       _logger.i('Cancelling card: $id (reason: $reason)');

//       await _repository.cancelCard(id, reason);

//       // Remove from local list — the backend soft-deletes the card.
//       _cards = _cards.where((c) => c.id != id).toList();

//       // Clear selectedCard if it was the cancelled card.
//       if (_selectedCard?.id == id) {
//         _selectedCard = null;
//       }

//       _setLoading(false);

//       _logger.i('Card cancelled and removed from list: $id');
//     } on CardNotFoundException catch (e) {
//       _logger.e('Card not found when cancelling: ${e.cardId}');
//       _setError('Card not found. Please refresh the list.');
//       _setLoading(false);
//     } on CardOperationException catch (e) {
//       _logger.e('Cannot cancel card $id: ${e.message}');
//       _setError(e.getUserMessage());
//       _setLoading(false);
//     } on NetworkException catch (e) {
//       _logger.e('Network error cancelling card $id: ${e.message}');
//       _setError('No internet connection. Please check your network.');
//       _setLoading(false);
//     } on UnauthorizedException catch (e) {
//       _logger.e('Unauthorized cancelling card $id: ${e.message}');
//       _setError('You are not authorized to cancel cards.');
//       _setLoading(false);
//     } on ApiException catch (e) {
//       _logger.e('API error cancelling card $id: ${e.message}');
//       _setError(e.message);
//       _setLoading(false);
//     } catch (e) {
//       _logger.e('Unexpected error cancelling card $id: $e');
//       _setError('Failed to cancel card. Please try again.');
//       _setLoading(false);
//     } finally {
//       _activeRequests.remove(requestId);
//     }
//   }

//   // ── Synchronous helpers ───────────────────────────────────────────────────

//   /// Clears [selectedCard]. Call before pushing the card detail route to
//   /// prevent a stale card flashing while the new one loads.
//   void clearSelectedCard() {
//     _logger.d('Clearing selected card');
//     _selectedCard = null;
//     notifyListeners();
//   }

//   /// Clears the current error message.
//   void clearError() {
//     if (_errorMessage != null) {
//       _logger.d('Clearing error message');
//       _errorMessage = null;
//       notifyListeners();
//     }
//   }

//   // ── Auto-refresh ──────────────────────────────────────────────────────────

//   void enableAutoRefresh() {
//     if (!_autoRefreshEnabled) {
//       _logger.i('Enabling card auto-refresh');
//       _autoRefreshEnabled = true;
//       _startAutoRefresh();
//     }
//   }

//   void disableAutoRefresh() {
//     if (_autoRefreshEnabled) {
//       _logger.i('Disabling card auto-refresh');
//       _autoRefreshEnabled = false;
//       _stopAutoRefresh();
//     }
//   }

//   void _startAutoRefresh() {
//     _stopAutoRefresh(); // Cancel any existing timer first

//     _autoRefreshTimer = Timer.periodic(_autoRefreshInterval, (_) {
//       _logger.d('Card auto-refresh triggered');
//       fetchMyCards();
//     });

//     _logger.d(
//       'Card auto-refresh timer started (${_autoRefreshInterval.inMinutes} minutes)',
//     );
//   }

//   void _stopAutoRefresh() {
//     _autoRefreshTimer?.cancel();
//     _autoRefreshTimer = null;
//     _logger.d('Card auto-refresh timer stopped');
//   }

//   // ── Private state helpers ─────────────────────────────────────────────────

//   /// Replaces the matching [CardListItem] in [_cards] with a lightweight
//   /// projection of the updated [CardModel]. The two types share `id`,
//   /// `maskedCardNumber`, `cardHolderName`, `cardType`, `status`,
//   /// `expiryDate`, `creditLimit`, `availableLimit`, `customerId`,
//   /// `accountNumber`, and `isInternational` — enough to rebuild the list
//   /// tile without a round-trip.
//   ///
//   /// If no matching entry exists (e.g. just issued), the list is untouched;
//   /// [fetchMyCards] is used for that case instead.
//   void _replaceCard(CardModel updated) {
//     final index = _cards.indexWhere((c) => c.id == updated.id);
//     if (index == -1) return;

//     _cards[index] = CardListItem(
//       id: updated.id,
//       maskedCardNumber: updated.maskedCardNumber,
//       cardHolderName: updated.cardHolderName,
//       cardType: updated.cardType.toJson(),
//       status: updated.status.toJson(),
//       expiryDate: updated.expiryDate,
//       creditLimit: updated.creditLimit,
//       availableLimit: updated.availableLimit,
//       customerId: updated.customerId,
//       accountNumber: updated.accountNumber,
//       isInternational: updated.isInternational,
//     );
//   }

//   /// Syncs [_selectedCard] when the updated card matches it.
//   void _syncSelectedCard(CardModel updated) {
//     if (_selectedCard?.id == updated.id) {
//       _selectedCard = updated;
//     }
//   }

//   // -- Primitive state setters (mirrors AccountProvider verbatim) ─────────

//   void _setLoading(bool loading) {
//     if (_isLoading != loading) {
//       _isLoading = loading;
//       notifyListeners();
//     }
//   }

//   void _setError(String message) {
//     _errorMessage = message;
//     notifyListeners();
//   }

//   /// Clears error without notifying listeners. Used at the start of every
//   /// operation before we're ready to notify (mirrors AccountProvider._clearError).
//   void _clearError() {
//     _errorMessage = null;
//   }

//   // ── Lifecycle ─────────────────────────────────────────────────────────────

//   @override
//   void dispose() {
//     _logger.d('CardProvider disposed');
//     _stopAutoRefresh();
//     _activeRequests.clear();
//     super.dispose();
//   }
// }
