class CardOperationException implements Exception {
  final String message;

  final int? cardId;

  final String? cardStatus;

  final dynamic data;

  final StackTrace? stackTrace;

  const CardOperationException({
    this.message = 'Card operation not permitted.',
    this.cardId,
    this.cardStatus,
    this.data,
    this.stackTrace,
  });

  factory CardOperationException.blocked(
    int cardId, {
    String? reason,
    dynamic data,
    StackTrace? stackTrace,
  }) {
    return CardOperationException(
      message: reason ?? 'This card is blocked.',
      cardId: cardId,
      cardStatus: 'BLOCKED',
      data: data,
      stackTrace: stackTrace,
    );
  }

  factory CardOperationException.cancelled(
    int cardId, {
    dynamic data,
    StackTrace? stackTrace,
  }) {
    return CardOperationException(
      message: 'This card has been cancelled and cannot be modified.',
      cardId: cardId,
      cardStatus: 'CANCELLED',
      data: data,
      stackTrace: stackTrace,
    );
  }

  factory CardOperationException.invalidOperation(
    int cardId,
    String reason, {
    dynamic data,
    StackTrace? stackTrace,
  }) {
    return CardOperationException(
      message: reason,
      cardId: cardId,
      data: data,
      stackTrace: stackTrace,
    );
  }

  bool get isBlocked => cardStatus == 'BLOCKED';

  bool get isCancelled => cardStatus == 'CANCELLED';

  @override
  String toString() {
    final buffer = StringBuffer('CardOperationException: $message');
    if (cardId != null) {
      buffer.write(' (Card ID: $cardId)');
    }
    if (cardStatus != null) {
      buffer.write(' (Status: $cardStatus)');
    }
    return buffer.toString();
  }

  String getUserMessage() => message;
}
