import 'dart:convert';

import 'tip_product.dart';
import 'tip_product_data_exception.dart';

typedef TipProductJsonLoader = Future<String> Function();

/// Strictly decodes tip-product JSON supplied by an injected loader.
final class TipProductDataSource {
  const TipProductDataSource(this._jsonLoader);

  final TipProductJsonLoader _jsonLoader;

  Future<List<TipProduct>> load() async {
    late final String source;
    try {
      source = await _jsonLoader();
    } on Object catch (error) {
      throw TipProductDataException(
        'Unable to load tip product data.',
        cause: error,
      );
    }

    late final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw TipProductDataException(
        'Tip product data must be valid JSON.',
        cause: error,
      );
    }

    if (decoded is! List<Object?>) {
      throw const TipProductDataException(
        'Tip product data must contain a JSON list.',
      );
    }

    final products = <TipProduct>[];
    for (var index = 0; index < decoded.length; index++) {
      final rawRecord = decoded[index];
      if (rawRecord is! Map<Object?, Object?>) {
        throw TipProductDataException(
          'Record $index must be a JSON object.',
        );
      }

      late final Map<String, Object?> record;
      try {
        record = Map<String, Object?>.from(rawRecord);
      } on Object catch (error) {
        throw TipProductDataException(
          'Record $index must use string field names.',
          cause: error,
        );
      }

      try {
        products.add(TipProduct.fromJson(record));
      } on TipProductDataException catch (error) {
        throw TipProductDataException(
          'Record $index: ${error.message}',
          cause: error,
        );
      }
    }

    return List<TipProduct>.unmodifiable(products);
  }
}
