class ApiConstantsExtension {
  ApiConstantsExtension._();


  static const String accountsBase = '/accounts';

  static const String myAccounts = '/api$accountsBase/my-accounts';

  static const String _accountsByCustomerTemplate =
      '/api$accountsBase/customer/{customerId}';

  static const String _accountByNumberTemplate =
      '/api$accountsBase/account-number/{accountNumber}';

  static const String _accountBalanceTemplate =
      '/api$accountsBase/{accountNumber}/balance';

  static const String accountStatement = '/api$accountsBase/statement';

  static const String _freezeAccountTemplate =
      '/api$accountsBase/{accountNumber}/freeze';

  static const String _unfreezeAccountTemplate =
      '/api$accountsBase/{accountNumber}/unfreeze';

  static const String _accountsByStatusTemplate =
      '/api$accountsBase/status/{status}';

  static const String _accountByIdTemplate = '/api$accountsBase/{id}';


  static const String branchesBase = '/branches';

  static const String allBranches = '/api$branchesBase';

  static const String _branchByIdTemplate = '/api$branchesBase/{id}';

  static const String _branchStatisticsTemplate =
      '/api$branchesBase/{id}/statistics';

  static const String _branchesByCityTemplate = '/api$branchesBase/city/{city}';

  static const String _branchByIfscTemplate =
      '/api$branchesBase/ifsc/{ifscCode}';

  static const String _branchByCodeTemplate =
      '/api$branchesBase/code/{branchCode}';

  static const String _branchesByStatusTemplate =
      '/api$branchesBase/status/{status}';

  static const String bankStatistics = '/api$branchesBase/statistics/bank';


  // ─────────────────────────────────────────────────────────────────────────
  // Cards
  // ─────────────────────────────────────────────────────────────────────────

  static const String cardsBase = '/cards';

  /// `GET /api/cards`  — staff: list all cards.
  /// `POST /api/cards` — staff: issue a new card.
  static const String allCards = '/api$cardsBase';

  static const String _cardByIdTemplate = '/api$cardsBase/{id}';

  static const String _cardsByCustomerTemplate =
      '/api$cardsBase/customer/{customerId}';

  static const String _cardsByAccountTemplate =
      '/api$cardsBase/account/{accountId}';

  static const String _cardsByStatusTemplate =
      '/api$cardsBase/status/{status}';

  /// `GET /api/cards/expiring-soon`
  static const String expiringSoonCards = '/api$cardsBase/expiring-soon';

  static const String _activateCardTemplate = '/api$cardsBase/{id}/activate';

  static const String _blockCardTemplate = '/api$cardsBase/{id}/block';

  static const String _unblockCardTemplate = '/api$cardsBase/{id}/unblock';

  static const String _updateCardStatusTemplate = '/api$cardsBase/{id}/status';

  static const String _updateCardPinTemplate = '/api$cardsBase/{id}/pin';

  static const String _updateCardLimitTemplate = '/api$cardsBase/{id}/limit';

  static const String _deleteCardTemplate = '/api$cardsBase/{id}';


  // ─────────────────────────────────────────────────────────────────────────
  // Account static helpers
  // ─────────────────────────────────────────────────────────────────────────

  static String getAccountsByCustomer(String customerId) {
    return _accountsByCustomerTemplate.replaceAll('{customerId}', customerId);
  }

  static String getAccountByNumber(String accountNumber) {
    return _accountByNumberTemplate.replaceAll(
      '{accountNumber}',
      accountNumber,
    );
  }

  static String getAccountBalance(String accountNumber) {
    return _accountBalanceTemplate.replaceAll('{accountNumber}', accountNumber);
  }

  static String getFreezeAccount(String accountNumber) {
    return _freezeAccountTemplate.replaceAll('{accountNumber}', accountNumber);
  }

  static String getUnfreezeAccount(String accountNumber) {
    return _unfreezeAccountTemplate.replaceAll(
      '{accountNumber}',
      accountNumber,
    );
  }

  static String getAccountsByStatus(String status) {
    return _accountsByStatusTemplate.replaceAll('{status}', status);
  }

  static String getAccountById(int id) {
    return _accountByIdTemplate.replaceAll('{id}', id.toString());
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Branch static helpers
  // ─────────────────────────────────────────────────────────────────────────

  static String getBranchById(int id) {
    return _branchByIdTemplate.replaceAll('{id}', id.toString());
  }

  static String getBranchStatistics(int branchId) {
    return _branchStatisticsTemplate.replaceAll('{id}', branchId.toString());
  }

  static String getBranchesByCity(String city) {
    return _branchesByCityTemplate.replaceAll('{city}', city);
  }

  static String getBranchByIfsc(String ifscCode) {
    return _branchByIfscTemplate.replaceAll('{ifscCode}', ifscCode);
  }

  static String getBranchByCode(String branchCode) {
    return _branchByCodeTemplate.replaceAll('{branchCode}', branchCode);
  }

  static String getBranchesByStatus(String status) {
    return _branchesByStatusTemplate.replaceAll('{status}', status);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Card static helpers
  // ─────────────────────────────────────────────────────────────────────────

  /// `GET /api/cards/{id}`
  static String getCardById(int id) {
    return _cardByIdTemplate.replaceAll('{id}', id.toString());
  }

  /// `GET /api/cards/customer/{customerId}`
  static String getCardsByCustomer(String customerId) {
    return _cardsByCustomerTemplate.replaceAll('{customerId}', customerId);
  }

  /// `GET /api/cards/account/{accountId}`
  static String getCardsByAccount(int accountId) {
    return _cardsByAccountTemplate.replaceAll(
      '{accountId}',
      accountId.toString(),
    );
  }

  /// `GET /api/cards/status/{status}`
  static String getCardsByStatus(String status) {
    return _cardsByStatusTemplate.replaceAll('{status}', status);
  }

  /// `PATCH /api/cards/{id}/activate`
  static String activateCard(int id) {
    return _activateCardTemplate.replaceAll('{id}', id.toString());
  }

  /// `PATCH /api/cards/{id}/block`
  static String blockCard(int id) {
    return _blockCardTemplate.replaceAll('{id}', id.toString());
  }

  /// `PATCH /api/cards/{id}/unblock`
  static String unblockCard(int id) {
    return _unblockCardTemplate.replaceAll('{id}', id.toString());
  }

  /// `PUT /api/cards/{id}/status`
  static String updateCardStatus(int id) {
    return _updateCardStatusTemplate.replaceAll('{id}', id.toString());
  }

  /// `PATCH /api/cards/{id}/pin`
  static String updateCardPin(int id) {
    return _updateCardPinTemplate.replaceAll('{id}', id.toString());
  }

  /// `PATCH /api/cards/{id}/limit`
  static String updateCardLimit(int id) {
    return _updateCardLimitTemplate.replaceAll('{id}', id.toString());
  }

  /// `DELETE /api/cards/{id}`
  static String deleteCard(int id) {
    return _deleteCardTemplate.replaceAll('{id}', id.toString());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Convenience extension — mirrors ApiConstantsAccountExtension pattern
// ─────────────────────────────────────────────────────────────────────────────

extension ApiConstantsAccountExtension on Type {
  String get myAccounts => ApiConstantsExtension.myAccounts;
  String accountsByCustomer(String customerId) =>
      ApiConstantsExtension.getAccountsByCustomer(customerId);
  String accountByNumber(String accountNumber) =>
      ApiConstantsExtension.getAccountByNumber(accountNumber);
  String accountBalance(String accountNumber) =>
      ApiConstantsExtension.getAccountBalance(accountNumber);
  String get accountStatement => ApiConstantsExtension.accountStatement;
  String freezeAccount(String accountNumber) =>
      ApiConstantsExtension.getFreezeAccount(accountNumber);
  String unfreezeAccount(String accountNumber) =>
      ApiConstantsExtension.getUnfreezeAccount(accountNumber);
  String accountsByStatus(String status) =>
      ApiConstantsExtension.getAccountsByStatus(status);
  String accountById(int id) => ApiConstantsExtension.getAccountById(id);

  String get allBranches => ApiConstantsExtension.allBranches;
  String branchById(int id) => ApiConstantsExtension.getBranchById(id);
  String branchStatistics(int branchId) =>
      ApiConstantsExtension.getBranchStatistics(branchId);
  String branchesByCity(String city) =>
      ApiConstantsExtension.getBranchesByCity(city);
  String branchByIfsc(String ifscCode) =>
      ApiConstantsExtension.getBranchByIfsc(ifscCode);
  String branchByCode(String branchCode) =>
      ApiConstantsExtension.getBranchByCode(branchCode);
  String branchesByStatus(String status) =>
      ApiConstantsExtension.getBranchesByStatus(status);
  String get bankStatistics => ApiConstantsExtension.bankStatistics;
}

extension ApiConstantsCardExtension on Type {
  String get allCards => ApiConstantsExtension.allCards;
  String cardById(int id) => ApiConstantsExtension.getCardById(id);
  String cardsByCustomer(String customerId) =>
      ApiConstantsExtension.getCardsByCustomer(customerId);
  String cardsByAccount(int accountId) =>
      ApiConstantsExtension.getCardsByAccount(accountId);
  String cardsByStatus(String status) =>
      ApiConstantsExtension.getCardsByStatus(status);
  String get expiringSoonCards => ApiConstantsExtension.expiringSoonCards;
  String activateCard(int id) => ApiConstantsExtension.activateCard(id);
  String blockCard(int id) => ApiConstantsExtension.blockCard(id);
  String unblockCard(int id) => ApiConstantsExtension.unblockCard(id);
  String updateCardStatus(int id) =>
      ApiConstantsExtension.updateCardStatus(id);
  String updateCardPin(int id) => ApiConstantsExtension.updateCardPin(id);
  String updateCardLimit(int id) => ApiConstantsExtension.updateCardLimit(id);
  String deleteCard(int id) => ApiConstantsExtension.deleteCard(id);
}
