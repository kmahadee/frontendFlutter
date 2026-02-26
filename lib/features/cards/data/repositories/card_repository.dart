import '../models/card_model.dart';
import '../models/card_list_item.dart';
import '../models/card_requests.dart';

abstract class CardRepository {
  /// Fetches cards for the current user.
  ///
  /// For customers, pass the [customerId] to hit
  /// `GET /api/cards/customer/{customerId}`.
  ///
  /// For staff roles (ADMIN, BRANCH_MANAGER, CARD_OFFICER), omit [customerId]
  /// to hit `GET /api/cards` and receive all cards.
  Future<List<CardListItem>> getMyCards({String? customerId});

  /// `GET /api/cards/{id}`
  ///
  /// Throws [CardNotFoundException] when the card does not exist.
  Future<CardModel> getCardById(int id);

  /// `GET /api/cards/customer/{customerId}`
  ///
  /// Staff endpoint to retrieve all cards belonging to a specific customer.
  Future<List<CardListItem>> getCardsByCustomer(String customerId);

  /// `GET /api/cards/account/{accountId}`
  ///
  /// Retrieves all cards linked to a specific account.
  Future<List<CardListItem>> getCardsByAccount(int accountId);

  /// `GET /api/cards/status/{status}`  [staff only]
  ///
  /// Retrieves cards filtered by [status] (e.g. "ACTIVE", "BLOCKED").
  Future<List<CardListItem>> getCardsByStatus(String status);

  /// `GET /api/cards/expiring-soon`  [staff only]
  ///
  /// Retrieves cards that are expiring soon.
  Future<List<CardListItem>> getExpiringSoonCards();

  /// `POST /api/cards`  [ADMIN, BRANCH_MANAGER, CARD_OFFICER]
  ///
  /// Issues a new card for a customer account.
  /// The returned [CardModel] will contain [CardModel.temporaryPin] on
  /// successful issuance — this value is only present in the issue response.
  Future<CardModel> issueCard(CardIssueRequest request);

  /// `PATCH /api/cards/{id}/activate`
  ///
  /// Activates an INACTIVE card. The card must not be CANCELLED.
  Future<CardModel> activateCard(int id);

  /// `PATCH /api/cards/{id}/block?reason={reason}`
  ///
  /// Blocks an ACTIVE card. [reason] is required by the backend.
  Future<CardModel> blockCard(int id, String reason);

  /// `PATCH /api/cards/{id}/unblock`  [staff only]
  ///
  /// Unblocks a BLOCKED card.
  Future<CardModel> unblockCard(int id);

  /// `PUT /api/cards/{id}/status`
  ///
  /// General-purpose status update. Allows transitioning to ACTIVE, BLOCKED,
  /// or CANCELLED via [CardStatusUpdate].
  Future<CardModel> updateCardStatus(int id, CardStatusUpdate request);

  /// `PATCH /api/cards/{id}/pin`
  ///
  /// Updates the card PIN. Requires the existing [CardPinUpdate.oldPin] and
  /// a new 4-digit [CardPinUpdate.newPin].
  Future<CardModel> updateCardPin(int id, CardPinUpdate request);

  /// `PATCH /api/cards/{id}/limit`  [staff only]
  ///
  /// Updates the credit limit on a CREDIT_CARD. The new limit must be ≥ the
  /// current outstanding balance and ≤ 1,000,000.
  Future<CardModel> updateCardLimit(int id, CardLimitUpdate request);

  /// `DELETE /api/cards/{id}?reason={reason}`  [staff only]
  ///
  /// Cancels (soft-deletes) a card. [reason] is required by the backend.
  Future<void> cancelCard(int id, String reason);
}
