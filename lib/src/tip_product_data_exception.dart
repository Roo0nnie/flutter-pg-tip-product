/// Describes invalid or unavailable tip-product source data.
final class TipProductDataException implements Exception {
  const TipProductDataException(this.message, {this.cause});

  /// A human-readable description of the data problem.
  final String message;

  /// The underlying decoding or loading failure, when available.
  final Object? cause;

  @override
  String toString() => 'TipProductDataException: $message';
}
