import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ph_tip_product/ph_tip_product.dart';
import 'package:ph_tip_product/src/tip_product_data_source.dart';

void main() {
  group('TipProduct.fromJson', () {
    test('preserves a valid source record', () {
      final product = TipProduct.fromJson(<String, Object?>{
        'region': 13,
        'tippProductId': 1,
        'productCode': 'P15',
        'productDesc': 'Plan 15',
        'amountCover': 15000,
        'termType': TipTermType.adss,
        'isActive': true,
      });

      expect(
        product,
        const TipProduct(
          region: 13,
          tippProductId: 1,
          productCode: 'P15',
          productDesc: 'Plan 15',
          amountCover: 15000,
          termType: TipTermType.adss,
          isActive: true,
        ),
      );
      expect(product.hasAmountCover, isTrue);
    });

    test('preserves a null amount cover', () {
      final product = TipProduct.fromJson(<String, Object?>{
        'region': 1,
        'tippProductId': 22,
        'productCode': 'PF-EL',
        'productDesc': 'EMERGENCY LOAN',
        'amountCover': null,
        'termType': TipTermType.lrpp,
        'isActive': true,
      });

      expect(product.amountCover, isNull);
      expect(product.hasAmountCover, isFalse);
    });

    for (final invalidField in <({
      String field,
      Object? value,
      String expectedMessage,
    })>[
      (field: 'region', value: 0, expectedMessage: 'region'),
      (field: 'region', value: 14, expectedMessage: 'region'),
      (field: 'region', value: '13', expectedMessage: 'region'),
      (field: 'tippProductId', value: 0, expectedMessage: 'tippProductId'),
      (field: 'tippProductId', value: '1', expectedMessage: 'tippProductId'),
      (field: 'productCode', value: '', expectedMessage: 'productCode'),
      (field: 'productCode', value: 15, expectedMessage: 'productCode'),
      (field: 'productDesc', value: ' ', expectedMessage: 'productDesc'),
      (field: 'amountCover', value: -1, expectedMessage: 'amountCover'),
      (field: 'amountCover', value: '15000', expectedMessage: 'amountCover'),
      (field: 'termType', value: 0, expectedMessage: 'termType'),
      (field: 'termType', value: 4, expectedMessage: 'termType'),
      (field: 'isActive', value: 1, expectedMessage: 'isActive'),
    ]) {
      test('rejects invalid ${invalidField.field}', () {
        final json = <String, Object?>{
          'region': 13,
          'tippProductId': 1,
          'productCode': 'P15',
          'productDesc': 'Plan 15',
          'amountCover': 15000,
          'termType': TipTermType.adss,
          'isActive': true,
        };
        json[invalidField.field] = invalidField.value;

        expect(
          () => TipProduct.fromJson(json),
          throwsA(
            isA<TipProductDataException>().having(
              (error) => error.message,
              'message',
              contains(invalidField.expectedMessage),
            ),
          ),
        );
      });
    }
  });

  group('TipProductDataSource', () {
    test('loads a valid list', () async {
      final source = TipProductDataSource(() async {
        return jsonEncode(<Map<String, Object?>>[
          <String, Object?>{
            'region': 13,
            'tippProductId': 1,
            'productCode': 'P15',
            'productDesc': 'Plan 15',
            'amountCover': 15000,
            'termType': TipTermType.adss,
            'isActive': true,
          },
        ]);
      });

      final products = await source.load();
      expect(products, hasLength(1));
      expect(products.single.productDesc, 'Plan 15');
    });

    test('rejects a non-list root', () async {
      final source = TipProductDataSource(() async => '{}');

      expect(
        () => source.load(),
        throwsA(isA<TipProductDataException>()),
      );
    });
  });
}
