import 'card_enums.dart';

/// Maps to CardIssueRequestDTO
class CardIssueRequest {
  final String customerId;
  final int accountId;
  final CardType cardType;
  final double? creditLimit;
  final bool isInternational;
  final bool isOnlinePurchaseEnabled;
  final bool isContactless;

  const CardIssueRequest({
    required this.customerId,
    required this.accountId,
    required this.cardType,
    this.creditLimit,
    required this.isInternational,
    required this.isOnlinePurchaseEnabled,
    required this.isContactless,
  });

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'accountId': accountId,
      'cardType': cardType.toJson(),
      if (creditLimit != null) 'creditLimit': creditLimit,
      'isInternational': isInternational,
      'isOnlinePurchaseEnabled': isOnlinePurchaseEnabled,
      'isContactless': isContactless,
    };
  }

  @override
  String toString() =>
      'CardIssueRequest(customerId: $customerId, accountId: $accountId, cardType: $cardType)';
}

/// Maps to CardStatusUpdateDTO
class CardStatusUpdate {
  final CardStatus status;
  final String? reason;

  const CardStatusUpdate({
    required this.status,
    this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      'status': status.toJson(),
      if (reason != null) 'reason': reason,
    };
  }

  @override
  String toString() => 'CardStatusUpdate(status: $status)';
}

/// Maps to CardLimitUpdateDTO
class CardLimitUpdate {
  final double creditLimit;

  const CardLimitUpdate({required this.creditLimit});

  Map<String, dynamic> toJson() {
    return {
      'creditLimit': creditLimit,
    };
  }

  @override
  String toString() => 'CardLimitUpdate(creditLimit: $creditLimit)';
}

/// Maps to CardPinUpdateDTO
class CardPinUpdate {
  final String oldPin;
  final String newPin;

  const CardPinUpdate({
    required this.oldPin,
    required this.newPin,
  });

  Map<String, dynamic> toJson() {
    return {
      'oldPin': oldPin,
      'newPin': newPin,
    };
  }

  @override
  String toString() => 'CardPinUpdate(oldPin: ****, newPin: ****)';
}
