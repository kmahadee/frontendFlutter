import 'card_enums.dart';

class CardModel {
  final int? id;
  final String? maskedCardNumber;
  final String? cardHolderName;
  final CardType? cardType;
  final DateTime? expiryDate;
  final CardStatus? status;
  final String? customerId;
  final String? customerName;
  final int? accountId;
  final String? accountNumber;
  final double? creditLimit;
  final double? availableLimit;
  final double? outstandingBalance;
  final bool? isInternational;
  final bool? isOnlinePurchaseEnabled;
  final bool? isContactless;
  final DateTime? issueDate;
  final DateTime? activationDate;
  final DateTime? blockDate;
  final String? blockReason;
  final DateTime? createdDate;
  final DateTime? lastModified;
  final String? temporaryPin;

  const CardModel({
    this.id,
    this.maskedCardNumber,
    this.cardHolderName,
    this.cardType,
    this.expiryDate,
    this.status,
    this.customerId,
    this.customerName,
    this.accountId,
    this.accountNumber,
    this.creditLimit,
    this.availableLimit,
    this.outstandingBalance,
    this.isInternational,
    this.isOnlinePurchaseEnabled,
    this.isContactless,
    this.issueDate,
    this.activationDate,
    this.blockDate,
    this.blockReason,
    this.createdDate,
    this.lastModified,
    this.temporaryPin,
  });

  factory CardModel.fromJson(Map<String, dynamic> json) {
    return CardModel(
      id: json['id'] as int?,
      maskedCardNumber: json['maskedCardNumber'] as String?,
      cardHolderName: json['cardHolderName'] as String?,
      cardType: CardType.fromJson(json['cardType'] as String?),
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      status: CardStatus.fromJson(json['status'] as String?),
      customerId: json['customerId'] as String?,
      customerName: json['customerName'] as String?,
      accountId: json['accountId'] as int?,
      accountNumber: json['accountNumber'] as String?,
      creditLimit: (json['creditLimit'] as num?)?.toDouble(),
      availableLimit: (json['availableLimit'] as num?)?.toDouble(),
      outstandingBalance: (json['outstandingBalance'] as num?)?.toDouble(),
      isInternational: json['isInternational'] as bool?,
      isOnlinePurchaseEnabled: json['isOnlinePurchaseEnabled'] as bool?,
      isContactless: json['isContactless'] as bool?,
      issueDate: json['issueDate'] != null
          ? DateTime.tryParse(json['issueDate'] as String)
          : null,
      activationDate: json['activationDate'] != null
          ? DateTime.tryParse(json['activationDate'] as String)
          : null,
      blockDate: json['blockDate'] != null
          ? DateTime.tryParse(json['blockDate'] as String)
          : null,
      blockReason: json['blockReason'] as String?,
      createdDate: json['createdDate'] != null
          ? DateTime.tryParse(json['createdDate'] as String)
          : null,
      lastModified: json['lastModified'] != null
          ? DateTime.tryParse(json['lastModified'] as String)
          : null,
      temporaryPin: json['temporaryPin'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (maskedCardNumber != null) 'maskedCardNumber': maskedCardNumber,
      if (cardHolderName != null) 'cardHolderName': cardHolderName,
      if (cardType != null) 'cardType': cardType!.toJson(),
      if (expiryDate != null) 'expiryDate': expiryDate!.toIso8601String().split('T').first,
      if (status != null) 'status': status!.toJson(),
      if (customerId != null) 'customerId': customerId,
      if (customerName != null) 'customerName': customerName,
      if (accountId != null) 'accountId': accountId,
      if (accountNumber != null) 'accountNumber': accountNumber,
      if (creditLimit != null) 'creditLimit': creditLimit,
      if (availableLimit != null) 'availableLimit': availableLimit,
      if (outstandingBalance != null) 'outstandingBalance': outstandingBalance,
      if (isInternational != null) 'isInternational': isInternational,
      if (isOnlinePurchaseEnabled != null) 'isOnlinePurchaseEnabled': isOnlinePurchaseEnabled,
      if (isContactless != null) 'isContactless': isContactless,
      if (issueDate != null) 'issueDate': issueDate!.toIso8601String().split('T').first,
      if (activationDate != null) 'activationDate': activationDate!.toIso8601String().split('T').first,
      if (blockDate != null) 'blockDate': blockDate!.toIso8601String().split('T').first,
      if (blockReason != null) 'blockReason': blockReason,
      if (createdDate != null) 'createdDate': createdDate!.toIso8601String(),
      if (lastModified != null) 'lastModified': lastModified!.toIso8601String(),
      if (temporaryPin != null) 'temporaryPin': temporaryPin,
    };
  }

  // Computed helpers
  bool get isActive => status == CardStatus.active;
  bool get isBlocked => status == CardStatus.blocked;
  bool get isExpired => status == CardStatus.expired;
  bool get isCredit => cardType == CardType.creditCard;
  bool get isDebit => cardType == CardType.debitCard;

  /// Returns a display string like **** **** **** 4242
  /// Works with common masked formats such as "************4242" or "**** **** **** 4242"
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

  CardModel copyWith({
    int? id,
    String? maskedCardNumber,
    String? cardHolderName,
    CardType? cardType,
    DateTime? expiryDate,
    CardStatus? status,
    String? customerId,
    String? customerName,
    int? accountId,
    String? accountNumber,
    double? creditLimit,
    double? availableLimit,
    double? outstandingBalance,
    bool? isInternational,
    bool? isOnlinePurchaseEnabled,
    bool? isContactless,
    DateTime? issueDate,
    DateTime? activationDate,
    DateTime? blockDate,
    String? blockReason,
    DateTime? createdDate,
    DateTime? lastModified,
    String? temporaryPin,
  }) {
    return CardModel(
      id: id ?? this.id,
      maskedCardNumber: maskedCardNumber ?? this.maskedCardNumber,
      cardHolderName: cardHolderName ?? this.cardHolderName,
      cardType: cardType ?? this.cardType,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      accountId: accountId ?? this.accountId,
      accountNumber: accountNumber ?? this.accountNumber,
      creditLimit: creditLimit ?? this.creditLimit,
      availableLimit: availableLimit ?? this.availableLimit,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      isInternational: isInternational ?? this.isInternational,
      isOnlinePurchaseEnabled: isOnlinePurchaseEnabled ?? this.isOnlinePurchaseEnabled,
      isContactless: isContactless ?? this.isContactless,
      issueDate: issueDate ?? this.issueDate,
      activationDate: activationDate ?? this.activationDate,
      blockDate: blockDate ?? this.blockDate,
      blockReason: blockReason ?? this.blockReason,
      createdDate: createdDate ?? this.createdDate,
      lastModified: lastModified ?? this.lastModified,
      temporaryPin: temporaryPin ?? this.temporaryPin,
    );
  }

  @override
  String toString() => 'CardModel(id: $id, maskedDisplay: $maskedDisplay, status: $status)';
}
