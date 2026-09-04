import 'crop_variety_data_exception.dart';

/// One crop-variety record from the bundled PCIC/PABS reference data.
final class CropVariety {
  const CropVariety({
    required this.varietyId,
    required this.lineCode,
    required this.varietyName,
    required this.growthStage,
    required this.region,
  });

  /// The identifier that the consuming application sends to PABS.
  final int varietyId;

  /// The source line code, such as `RC` or `CR`.
  final String lineCode;

  /// The farmer-facing variety name from the source data.
  final String varietyName;

  /// The source growth-stage value, or `null` when not classified.
  final String? growthStage;

  /// The exact numeric region supplied by the source data.
  final int region;

  /// Creates a typed variety while preserving valid source values.
  factory CropVariety.fromJson(Map<String, Object?> json) {
    final varietyId = json['varietyID'];
    if (varietyId is! int || varietyId <= 0) {
      throw const CropVarietyDataException(
        'Field "varietyID" must be a positive integer.',
      );
    }

    final lineCode = json['lineCode'];
    if (lineCode is! String || lineCode.trim().isEmpty) {
      throw const CropVarietyDataException(
        'Field "lineCode" must be a non-empty string.',
      );
    }

    final varietyName = json['varietyName'];
    if (varietyName is! String || varietyName.trim().isEmpty) {
      throw const CropVarietyDataException(
        'Field "varietyName" must be a non-empty string.',
      );
    }

    final growthStage = json['growthStage'];
    if (growthStage != null && growthStage is! String) {
      throw const CropVarietyDataException(
        'Field "growthStage" must be a string or null.',
      );
    }

    final region = json['Region'];
    if (region is! int || region < 1 || region > 13) {
      throw const CropVarietyDataException(
        'Field "Region" must be an integer from 1 through 13.',
      );
    }

    return CropVariety(
      varietyId: varietyId,
      lineCode: lineCode,
      varietyName: varietyName,
      growthStage: growthStage as String?,
      region: region,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CropVariety &&
            other.varietyId == varietyId &&
            other.lineCode == lineCode &&
            other.varietyName == varietyName &&
            other.growthStage == growthStage &&
            other.region == region;
  }

  @override
  int get hashCode => Object.hash(
        varietyId,
        lineCode,
        varietyName,
        growthStage,
        region,
      );

  @override
  String toString() {
    return 'CropVariety('
        'varietyId: $varietyId, '
        'lineCode: $lineCode, '
        'varietyName: $varietyName, '
        'growthStage: $growthStage, '
        'region: $region)';
  }
}
