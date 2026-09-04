import 'dart:convert';

import 'crop_variety.dart';
import 'crop_variety_data_exception.dart';

typedef CropVarietyJsonLoader = Future<String> Function();

/// Strictly decodes crop-variety JSON supplied by an injected loader.
final class CropVarietyDataSource {
  const CropVarietyDataSource(this._jsonLoader);

  final CropVarietyJsonLoader _jsonLoader;

  Future<List<CropVariety>> load() async {
    late final String source;
    try {
      source = await _jsonLoader();
    } on Object catch (error) {
      throw CropVarietyDataException(
        'Unable to load crop variety data.',
        cause: error,
      );
    }

    late final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw CropVarietyDataException(
        'Crop variety data must be valid JSON.',
        cause: error,
      );
    }

    if (decoded is! List<Object?>) {
      throw const CropVarietyDataException(
        'Crop variety data must contain a JSON list.',
      );
    }

    final varieties = <CropVariety>[];
    for (var index = 0; index < decoded.length; index++) {
      final rawRecord = decoded[index];
      if (rawRecord is! Map<Object?, Object?>) {
        throw CropVarietyDataException(
          'Record $index must be a JSON object.',
        );
      }

      late final Map<String, Object?> record;
      try {
        record = Map<String, Object?>.from(rawRecord);
      } on Object catch (error) {
        throw CropVarietyDataException(
          'Record $index must use string field names.',
          cause: error,
        );
      }

      try {
        varieties.add(CropVariety.fromJson(record));
      } on CropVarietyDataException catch (error) {
        throw CropVarietyDataException(
          'Record $index: ${error.message}',
          cause: error,
        );
      }
    }

    return List<CropVariety>.unmodifiable(varieties);
  }
}
