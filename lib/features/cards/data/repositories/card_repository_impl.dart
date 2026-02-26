import 'package:logger/logger.dart';
import 'package:vantedge/core/api/interceptors/dio_client.dart';
import 'package:vantedge/core/constants/api_constants_extension.dart'; // Will be created in Step 17
import 'package:vantedge/core/exceptions/api_exceptions.dart';
import '../models/card_model.dart';
import '../models/card_list_item.dart';
import '../models/card_requests.dart';
import '../../domain/exceptions/card_not_found_exception.dart';
import '../../domain/exceptions/card_operation_exception.dart';
import 'card_repository.dart';

class CardRepositoryImpl implements CardRepository {
  final DioClient _dioClient;
  final Logger _logger = Logger();

  static const int _maxRetries = 2;
  static const Duration _retryDelay = Duration(milliseconds: 500);

  CardRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  @override
  Future<List<CardListItem>> getMyCards({String? customerId}) async {
    return _executeWithRetry(
      operation: () async {
        final endpoint = customerId != null
            ? ApiConstantsExtension.getCardsByCustomer(customerId)
            : ApiConstantsExtension.allCards;

        _logger.i(customerId != null
            ? 'Fetching cards for customer: $customerId'
            : 'Fetching all cards (staff view)');

        final response = await _dioClient.get<Map<String, dynamic>>(endpoint);
        final List<dynamic> cardsList = response['data'] as List<dynamic>;
        final cards = cardsList
            .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
            .toList();

        _logger.i('Fetched ${cards.length} cards');
        return cards;
      },
      operationName: 'getMyCards',
    );
  }

  @override
  Future<CardModel> getCardById(int id) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Fetching card details for ID: $id');
        final response = await _dioClient.get<Map<String, dynamic>>(
          ApiConstantsExtension.getCardById(id),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card details fetched successfully: $id');
        return card;
      },
      operationName: 'getCardById',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<List<CardListItem>> getCardsByCustomer(String customerId) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Fetching cards for customer ID: $customerId');
        final response = await _dioClient.get<Map<String, dynamic>>(
          ApiConstantsExtension.getCardsByCustomer(customerId),
        );
        final List<dynamic> cardsList = response['data'] as List<dynamic>;
        final cards = cardsList
            .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
            .toList();
        _logger.i('Fetched ${cards.length} cards for customer: $customerId');
        return cards;
      },
      operationName: 'getCardsByCustomer',
    );
  }

  @override
  Future<List<CardListItem>> getCardsByAccount(int accountId) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Fetching cards for account ID: $accountId');
        final response = await _dioClient.get<Map<String, dynamic>>(
          ApiConstantsExtension.getCardsByAccount(accountId),
        );
        final List<dynamic> cardsList = response['data'] as List<dynamic>;
        final cards = cardsList
            .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
            .toList();
        _logger.i('Fetched ${cards.length} cards for account: $accountId');
        return cards;
      },
      operationName: 'getCardsByAccount',
    );
  }

  @override
  Future<List<CardListItem>> getCardsByStatus(String status) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Fetching cards with status: $status');
        final response = await _dioClient.get<Map<String, dynamic>>(
          ApiConstantsExtension.getCardsByStatus(status),
        );
        final List<dynamic> cardsList = response['data'] as List<dynamic>;
        final cards = cardsList
            .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
            .toList();
        _logger.i('Fetched ${cards.length} cards with status: $status');
        return cards;
      },
      operationName: 'getCardsByStatus',
    );
  }

  @override
  Future<List<CardListItem>> getExpiringSoonCards() async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Fetching cards expiring soon');
        final response = await _dioClient.get<Map<String, dynamic>>(
          ApiConstantsExtension.expiringSoonCards,
        );
        final List<dynamic> cardsList = response['data'] as List<dynamic>;
        final cards = cardsList
            .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
            .toList();
        _logger.i('Fetched ${cards.length} cards expiring soon');
        return cards;
      },
      operationName: 'getExpiringSoonCards',
    );
  }

  @override
  Future<CardModel> issueCard(CardIssueRequest request) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Issuing ${request.cardType.toJson()} card for customer: ${request.customerId}');
        final response = await _dioClient.post<Map<String, dynamic>>(
          ApiConstantsExtension.allCards,
          data: request.toJson(),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card issued successfully');
        return card;
      },
      operationName: 'issueCard',
    );
  }

  @override
  Future<CardModel> activateCard(int id) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Activating card: $id');
        final response = await _dioClient.patch<Map<String, dynamic>>(
          ApiConstantsExtension.activateCard(id),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card activated successfully: $id');
        return card;
      },
      operationName: 'activateCard',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<CardModel> blockCard(int id, String reason) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Blocking card: $id (reason: $reason)');
        final response = await _dioClient.patch<Map<String, dynamic>>(
          ApiConstantsExtension.blockCard(id),
          queryParameters: {'reason': reason},
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card blocked successfully: $id');
        return card;
      },
      operationName: 'blockCard',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<CardModel> unblockCard(int id) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Unblocking card: $id');
        final response = await _dioClient.patch<Map<String, dynamic>>(
          ApiConstantsExtension.unblockCard(id),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card unblocked successfully: $id');
        return card;
      },
      operationName: 'unblockCard',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<CardModel> updateCardStatus(int id, CardStatusUpdate request) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Updating status for card: $id → ${request.status.toJson()}');
        final response = await _dioClient.put<Map<String, dynamic>>(
          ApiConstantsExtension.updateCardStatus(id),
          data: request.toJson(),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card status updated successfully: $id');
        return card;
      },
      operationName: 'updateCardStatus',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<CardModel> updateCardPin(int id, CardPinUpdate request) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Updating PIN for card: $id');
        final response = await _dioClient.patch<Map<String, dynamic>>(
          ApiConstantsExtension.updateCardPin(id),
          data: request.toJson(),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card PIN updated successfully: $id');
        return card;
      },
      operationName: 'updateCardPin',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<CardModel> updateCardLimit(int id, CardLimitUpdate request) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Updating credit limit for card: $id → ${request.creditLimit}');
        final response = await _dioClient.patch<Map<String, dynamic>>(
          ApiConstantsExtension.updateCardLimit(id),
          data: request.toJson(),
        );
        final card = CardModel.fromJson(response['data'] as Map<String, dynamic>);
        _logger.i('Card limit updated successfully: $id');
        return card;
      },
      operationName: 'updateCardLimit',
      onError: (error) => _handleCardError(error, id),
    );
  }

  @override
  Future<void> cancelCard(int id, String reason) async {
    return _executeWithRetry(
      operation: () async {
        _logger.i('Cancelling card: $id (reason: $reason)');
        await _dioClient.delete<Map<String, dynamic>>(
          ApiConstantsExtension.deleteCard(id),
          queryParameters: {'reason': reason},
        );
        _logger.i('Card cancelled successfully: $id');
      },
      operationName: 'cancelCard',
      onError: (error) => _handleCardError(error, id),
    );
  }

  Future<T> _executeWithRetry<T>({
    required Future<T> Function() operation,
    required String operationName,
    void Function(dynamic error)? onError,
  }) async {
    int retryCount = 0;
    while (true) {
      try {
        return await operation();
      } catch (e) {
        if (onError != null) onError(e);
        final isRetryable = _isRetryableError(e);
        final shouldRetry = isRetryable && retryCount < _maxRetries;
        if (shouldRetry) {
          retryCount++;
          _logger.w('$operationName failed (attempt $retryCount/$_maxRetries), retrying...');
          await Future.delayed(_retryDelay * retryCount);
          continue;
        }
        _logger.e('$operationName failed after $retryCount retries: $e');
        rethrow;
      }
    }
  }

  bool _isRetryableError(dynamic error) {
    return error is NetworkException ||
        error is TimeoutException ||
        (error is ApiException && error.statusCode == 503);
  }

  void _handleCardError(dynamic error, int cardId) {
    if (error is NotFoundException) {
      throw CardNotFoundException.forId(cardId, data: error.data, stackTrace: error.stackTrace);
    }
    if (error is ForbiddenException) {
      final errorMessage = error.message.toLowerCase();
      if (errorMessage.contains('block')) {
        throw CardOperationException.blocked(cardId, reason: error.message,
            data: error.data, stackTrace: error.stackTrace);
      }
      if (errorMessage.contains('cancel')) {
        throw CardOperationException.cancelled(cardId,
            data: error.data, stackTrace: error.stackTrace);
      }
      throw error;
    }
    if (error is BadRequestException) {
      final errorMessage = error.message.toLowerCase();
      _logger.w('Card operation rejected for card $cardId: ${error.message}');
      if (errorMessage.contains('cancel')) {
        throw CardOperationException.cancelled(cardId,
            data: error.data, stackTrace: error.stackTrace);
      }
      if (errorMessage.contains('block')) {
        throw CardOperationException.blocked(cardId, reason: error.message,
            data: error.data, stackTrace: error.stackTrace);
      }
      throw CardOperationException.invalidOperation(cardId, error.message,
          data: error.data, stackTrace: error.stackTrace);
    }
    if (error is UnauthorizedException) {
      _logger.w('Unauthorized access to card $cardId');
      throw error;
    }
    if (error is ApiException) {
      _logger.e('API error for card $cardId: ${error.message}');
      throw error;
    }
  }
}


// import 'package:logger/logger.dart';
// import 'package:vantedge/core/api/interceptors/dio_client.dart';
// import 'package:vantedge/core/constants/api_constants_extension.dart';
// import 'package:vantedge/core/exceptions/api_exceptions.dart';
// import '../models/card_model.dart';
// import '../models/card_list_item.dart';
// import '../models/card_requests.dart';
// // import '../domain/exceptions/card_not_found_exception.dart';
// import '../domain/exceptions/card_operation_exception.dart';
// import 'card_repository.dart';

// class CardRepositoryImpl implements CardRepository {
//   final DioClient _dioClient;
//   final Logger _logger = Logger();

//   static const int _maxRetries = 2;

//   static const Duration _retryDelay = Duration(milliseconds: 500);

//   CardRepositoryImpl({required DioClient dioClient})
//       : _dioClient = dioClient;

//   // ─────────────────────────────────────────────────────────────────────────
//   // Read operations
//   // ─────────────────────────────────────────────────────────────────────────

//   @override
//   Future<List<CardListItem>> getMyCards({String? customerId}) async {
//     return _executeWithRetry(
//       operation: () async {
//         final endpoint = customerId != null
//             ? ApiConstantsExtension.getCardsByCustomer(customerId)
//             : ApiConstantsExtension.allCards;

//         _logger.i(
//           customerId != null
//               ? 'Fetching cards for customer: $customerId'
//               : 'Fetching all cards (staff view)',
//         );

//         final response = await _dioClient.get<Map<String, dynamic>>(endpoint);

//         final List<dynamic> cardsList = response['data'] as List<dynamic>;
//         final cards = cardsList
//             .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
//             .toList();

//         _logger.i('Fetched ${cards.length} cards');
//         return cards;
//       },
//       operationName: 'getMyCards',
//     );
//   }

//   @override
//   Future<CardModel> getCardById(int id) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Fetching card details for ID: $id');

//         final response = await _dioClient.get<Map<String, dynamic>>(
//           ApiConstantsExtension.getCardById(id),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card details fetched successfully: $id');
//         return card;
//       },
//       operationName: 'getCardById',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<List<CardListItem>> getCardsByCustomer(String customerId) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Fetching cards for customer ID: $customerId');

//         final response = await _dioClient.get<Map<String, dynamic>>(
//           ApiConstantsExtension.getCardsByCustomer(customerId),
//         );

//         final List<dynamic> cardsList = response['data'] as List<dynamic>;
//         final cards = cardsList
//             .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
//             .toList();

//         _logger.i(
//           'Fetched ${cards.length} cards for customer: $customerId',
//         );
//         return cards;
//       },
//       operationName: 'getCardsByCustomer',
//     );
//   }

//   @override
//   Future<List<CardListItem>> getCardsByAccount(int accountId) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Fetching cards for account ID: $accountId');

//         final response = await _dioClient.get<Map<String, dynamic>>(
//           ApiConstantsExtension.getCardsByAccount(accountId),
//         );

//         final List<dynamic> cardsList = response['data'] as List<dynamic>;
//         final cards = cardsList
//             .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
//             .toList();

//         _logger.i(
//           'Fetched ${cards.length} cards for account: $accountId',
//         );
//         return cards;
//       },
//       operationName: 'getCardsByAccount',
//     );
//   }

//   @override
//   Future<List<CardListItem>> getCardsByStatus(String status) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Fetching cards with status: $status');

//         final response = await _dioClient.get<Map<String, dynamic>>(
//           ApiConstantsExtension.getCardsByStatus(status),
//         );

//         final List<dynamic> cardsList = response['data'] as List<dynamic>;
//         final cards = cardsList
//             .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
//             .toList();

//         _logger.i('Fetched ${cards.length} cards with status: $status');
//         return cards;
//       },
//       operationName: 'getCardsByStatus',
//     );
//   }

//   @override
//   Future<List<CardListItem>> getExpiringSoonCards() async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Fetching cards expiring soon');

//         final response = await _dioClient.get<Map<String, dynamic>>(
//           ApiConstantsExtension.expiringSoonCards,
//         );

//         final List<dynamic> cardsList = response['data'] as List<dynamic>;
//         final cards = cardsList
//             .map((json) => CardListItem.fromJson(json as Map<String, dynamic>))
//             .toList();

//         _logger.i('Fetched ${cards.length} cards expiring soon');
//         return cards;
//       },
//       operationName: 'getExpiringSoonCards',
//     );
//   }

//   // ─────────────────────────────────────────────────────────────────────────
//   // Write operations
//   // ─────────────────────────────────────────────────────────────────────────

//   @override
//   Future<CardModel> issueCard(CardIssueRequest request) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i(
//           'Issuing ${request.cardType.toJson()} card for customer: '
//           '${request.customerId} on account: ${request.accountId}',
//         );

//         final response = await _dioClient.post<Map<String, dynamic>>(
//           ApiConstantsExtension.allCards,
//           data: request.toJson(),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i(
//           'Card issued successfully for customer: ${request.customerId}'
//           '${card.temporaryPin != null ? ' (temporary PIN present)' : ''}',
//         );
//         return card;
//       },
//       operationName: 'issueCard',
//     );
//   }

//   @override
//   Future<CardModel> activateCard(int id) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Activating card: $id');

//         final response = await _dioClient.patch<Map<String, dynamic>>(
//           ApiConstantsExtension.activateCard(id),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card activated successfully: $id');
//         return card;
//       },
//       operationName: 'activateCard',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<CardModel> blockCard(int id, String reason) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Blocking card: $id (reason: $reason)');

//         final response = await _dioClient.patch<Map<String, dynamic>>(
//           ApiConstantsExtension.blockCard(id),
//           queryParameters: {'reason': reason},
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card blocked successfully: $id');
//         return card;
//       },
//       operationName: 'blockCard',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<CardModel> unblockCard(int id) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Unblocking card: $id');

//         final response = await _dioClient.patch<Map<String, dynamic>>(
//           ApiConstantsExtension.unblockCard(id),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card unblocked successfully: $id');
//         return card;
//       },
//       operationName: 'unblockCard',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<CardModel> updateCardStatus(int id, CardStatusUpdate request) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i(
//           'Updating status for card: $id → ${request.status.toJson()}',
//         );

//         final response = await _dioClient.put<Map<String, dynamic>>(
//           ApiConstantsExtension.updateCardStatus(id),
//           data: request.toJson(),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card status updated successfully: $id');
//         return card;
//       },
//       operationName: 'updateCardStatus',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<CardModel> updateCardPin(int id, CardPinUpdate request) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Updating PIN for card: $id');

//         final response = await _dioClient.patch<Map<String, dynamic>>(
//           ApiConstantsExtension.updateCardPin(id),
//           data: request.toJson(),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card PIN updated successfully: $id');
//         return card;
//       },
//       operationName: 'updateCardPin',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<CardModel> updateCardLimit(int id, CardLimitUpdate request) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i(
//           'Updating credit limit for card: $id → ${request.creditLimit}',
//         );

//         final response = await _dioClient.patch<Map<String, dynamic>>(
//           ApiConstantsExtension.updateCardLimit(id),
//           data: request.toJson(),
//         );

//         final card = CardModel.fromJson(
//           response['data'] as Map<String, dynamic>,
//         );

//         _logger.i('Card limit updated successfully: $id');
//         return card;
//       },
//       operationName: 'updateCardLimit',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   @override
//   Future<void> cancelCard(int id, String reason) async {
//     return _executeWithRetry(
//       operation: () async {
//         _logger.i('Cancelling card: $id (reason: $reason)');

//         await _dioClient.delete<Map<String, dynamic>>(
//           ApiConstantsExtension.deleteCard(id),
//           queryParameters: {'reason': reason},
//         );

//         _logger.i('Card cancelled successfully: $id');
//       },
//       operationName: 'cancelCard',
//       onError: (error) => _handleCardError(error, id),
//     );
//   }

//   // ─────────────────────────────────────────────────────────────────────────
//   // Infrastructure helpers
//   // ─────────────────────────────────────────────────────────────────────────

//   Future<T> _executeWithRetry<T>({
//     required Future<T> Function() operation,
//     required String operationName,
//     void Function(dynamic error)? onError,
//   }) async {
//     int retryCount = 0;

//     while (true) {
//       try {
//         return await operation();
//       } catch (e) {
//         if (onError != null) {
//           onError(e);
//         }

//         final isRetryable = _isRetryableError(e);
//         final shouldRetry = isRetryable && retryCount < _maxRetries;

//         if (shouldRetry) {
//           retryCount++;
//           _logger.w(
//             '$operationName failed (attempt $retryCount/$_maxRetries), '
//             'retrying after ${_retryDelay.inMilliseconds}ms: $e',
//           );
//           await Future.delayed(_retryDelay * retryCount); // Exponential backoff
//           continue;
//         }

//         _logger.e('$operationName failed after $retryCount retries: $e');
//         rethrow;
//       }
//     }
//   }

//   bool _isRetryableError(dynamic error) {
//     return error is NetworkException ||
//         error is TimeoutException ||
//         (error is ApiException && error.statusCode == 503); // Service Unavailable
//   }

//   /// Maps generic API exceptions to card-specific domain exceptions where
//   /// appropriate. Mirrors the _handleAccountError pattern in
//   /// AccountRepositoryImpl.
//   void _handleCardError(dynamic error, int cardId) {
//     if (error is NotFoundException) {
//       throw CardNotFoundException.forId(
//         cardId,
//         data: error.data,
//         stackTrace: error.stackTrace,
//       );
//     }

//     if (error is ForbiddenException) {
//       final errorMessage = error.message.toLowerCase();

//       if (errorMessage.contains('block')) {
//         throw CardOperationException.blocked(
//           cardId,
//           reason: error.message,
//           data: error.data,
//           stackTrace: error.stackTrace,
//         );
//       }

//       if (errorMessage.contains('cancel')) {
//         throw CardOperationException.cancelled(
//           cardId,
//           data: error.data,
//           stackTrace: error.stackTrace,
//         );
//       }

//       // Branch/permission restriction — re-throw as-is for upper layers
//       throw error;
//     }

//     // The backend returns 400 for business rule violations such as:
//     // - Cannot activate a cancelled card
//     // - Reason required for blocking/cancelling
//     // - Invalid old PIN
//     // - New PIN same as old PIN
//     if (error is BadRequestException) {
//       final errorMessage = error.message.toLowerCase();
//       _logger.w('Card operation rejected for card $cardId: ${error.message}');

//       if (errorMessage.contains('cancel')) {
//         throw CardOperationException.cancelled(
//           cardId,
//           data: error.data,
//           stackTrace: error.stackTrace,
//         );
//       }

//       if (errorMessage.contains('block')) {
//         throw CardOperationException.blocked(
//           cardId,
//           reason: error.message,
//           data: error.data,
//           stackTrace: error.stackTrace,
//         );
//       }

//       throw CardOperationException.invalidOperation(
//         cardId,
//         error.message,
//         data: error.data,
//         stackTrace: error.stackTrace,
//       );
//     }

//     if (error is UnauthorizedException) {
//       _logger.w('Unauthorized access to card $cardId');
//       throw error;
//     }

//     if (error is ApiException) {
//       _logger.e('API error for card $cardId: ${error.message}');
//       throw error;
//     }
//   }
// }
