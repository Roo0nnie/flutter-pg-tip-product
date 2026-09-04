/// Describes invalid or unavailable crop-variety source data.
final class CropVarietyDataException implements Exception {
  const CropVarietyDataException(this.message, {this.cause});

  /// A human-readable description of the data problem.
  final String message;

  /// The underlying decoding or loading failure, when available.
  final Object? cause;

  @override
  String toString() => 'CropVarietyDataException: $message';
}
