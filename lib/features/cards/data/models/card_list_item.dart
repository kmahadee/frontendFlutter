import 'card_enums.dart';

class CardListItem {
  final int? id;
  final String? maskedCardNumber;
  final String? cardHolderName;
  final CardType? cardType;
  final CardStatus? status;
  final DateTime? expiryDate;
  final double? creditLimit;
  final double? availableLimit;
  final String? customerId;
  final String? accountNumber;
  final bool? isInternational;

  const CardListItem({
    this.id,
    this.maskedCardNumber,
    this.cardHolderName,
    this.cardType,
    this.status,
    this.expiryDate,
    this.creditLimit,
    this.availableLimit,
    this.customerId,
    this.accountNumber,
    this.isInternational,
  });

  factory CardListItem.fromJson(Map<String, dynamic> json) {
    return CardListItem(
      id: json['id'] as int?,
      maskedCardNumber: json['maskedCardNumber'] as String?,
      cardHolderName: json['cardHolderName'] as String?,
      cardType: CardType.fromJson(json['cardType'] as String?),
      status: CardStatus.fromJson(json['status'] as String?),
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      creditLimit: (json['creditLimit'] as num?)?.toDouble(),
      availableLimit: (json['availableLimit'] as num?)?.toDouble(),
      customerId: json['customerId'] as String?,
      accountNumber: json['accountNumber'] as String?,
      isInternational: json['isInternational'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (maskedCardNumber != null) 'maskedCardNumber': maskedCardNumber,
      if (cardHolderName != null) 'cardHolderName': cardHolderName,
      if (cardType != null) 'cardType': cardType!.toJson(),
      if (status != null) 'status': status!.toJson(),
      if (expiryDate != null) 'expiryDate': expiryDate!.toIso8601String().split('T').first,
      if (creditLimit != null) 'creditLimit': creditLimit,
      if (availableLimit != null) 'availableLimit': availableLimit,
      if (customerId != null) 'customerId': customerId,
      if (accountNumber != null) 'accountNumber': accountNumber,
      if (isInternational != null) 'isInternational': isInternational,
    };
  }

  // Computed helpers
  bool get isActive => status == CardStatus.active;
  bool get isBlocked => status == CardStatus.blocked;
  bool get isExpired => status == CardStatus.expired;
  bool get isCredit => cardType == CardType.creditCard;
  bool get isDebit => cardType == CardType.debitCard;

  /// Returns a display string like **** **** **** 4242
  String get maskedDisplay {
    if (maskedCardNumber == null || maskedCardNumber!.isEmpty) {
      return '**** **** **** ****';
    }
    final digits = maskedCardNumber!.replaceAll(RegExp(r'[^0-9*]'), '');
    if (digits.length >= 4) {
      final last4 = digits.substring(digits.length - 4);
      return '**** **** **** $last4';
    }
    return '**** **** **** ****';
  }

  @override
  String toString() => 'CardListItem(id: $id, maskedDisplay: $maskedDisplay, status: $status)';
}
