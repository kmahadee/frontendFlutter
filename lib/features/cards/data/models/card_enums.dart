enum CardStatus {
  active,
  inactive,
  blocked,
  expired,
  cancelled;

  static CardStatus fromJson(String? value) {
    switch (value?.toUpperCase()) {
      case 'ACTIVE':
        return CardStatus.active;
      case 'INACTIVE':
        return CardStatus.inactive;
      case 'BLOCKED':
        return CardStatus.blocked;
      case 'EXPIRED':
        return CardStatus.expired;
      case 'CANCELLED':
        return CardStatus.cancelled;
      default:
        return CardStatus.inactive;
    }
  }

  String toJson() {
    switch (this) {
      case CardStatus.active:
        return 'ACTIVE';
      case CardStatus.inactive:
        return 'INACTIVE';
      case CardStatus.blocked:
        return 'BLOCKED';
      case CardStatus.expired:
        return 'EXPIRED';
      case CardStatus.cancelled:
        return 'CANCELLED';
    }
  }
}

enum CardType {
  debitCard,
  creditCard,
  prepaidCard;

  static CardType fromJson(String? value) {
    switch (value?.toUpperCase()) {
      case 'DEBIT_CARD':
        return CardType.debitCard;
      case 'CREDIT_CARD':
        return CardType.creditCard;
      case 'PREPAID_CARD':
        return CardType.prepaidCard;
      default:
        return CardType.debitCard;
    }
  }

  String toJson() {
    switch (this) {
      case CardType.debitCard:
        return 'DEBIT_CARD';
      case CardType.creditCard:
        return 'CREDIT_CARD';
      case CardType.prepaidCard:
        return 'PREPAID_CARD';
    }
  }
}
