class CardNotFoundException implements Exception {
  final String message;

  final int? cardId;

  final String? maskedCardNumber;

  final dynamic data;

  final StackTrace? stackTrace;

  const CardNotFoundException({
    this.message = 'Card not found.',
    this.cardId,
    this.maskedCardNumber,
    this.data,
    this.stackTrace,
  });

  factory CardNotFoundException.forId(
    int id, {
    dynamic data,
    StackTrace? stackTrace,
  }) {
    return CardNotFoundException(
      message: 'Card not found with ID: $id',
      cardId: id,
      data: data,
      stackTrace: stackTrace,
    );
  }

  factory CardNotFoundException.forMaskedNumber(
    String maskedNumber, {
    dynamic data,
    StackTrace? stackTrace,
  }) {
    return CardNotFoundException(
      message: 'Card not found: $maskedNumber',
      maskedCardNumber: maskedNumber,
      data: data,
      stackTrace: stackTrace,
    );
  }

  @override
  String toString() {
    final buffer = StringBuffer('CardNotFoundException: $message');
    if (cardId != null) {
      buffer.write(' (Card ID: $cardId)');
    } else if (maskedCardNumber != null) {
      buffer.write(' (Card: $maskedCardNumber)');
    }
    return buffer.toString();
  }

  String getUserMessage() {
    if (cardId != null) {
      return 'No card found with the provided ID.';
    }
    return message;
  }
}
