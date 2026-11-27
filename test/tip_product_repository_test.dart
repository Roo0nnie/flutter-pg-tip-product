import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ph_tip_product/ph_tip_product.dart';

void main() {
  late TipProductRepository repository;

  setUp(() {
    repository = TipProductRepository.fromJsonLoader(() async {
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
        <String, Object?>{
          'region': 13,
          'tippProductId': 8,
          'productCode': 'P50',
          'productDesc': 'Plan 50',
          'amountCover': 50000,
          'termType': TipTermType.adss,
          'isActive': true,
        },
        <String, Object?>{
          'region': 13,
          'tippProductId': 17,
          'productCode': 'Family',
          'productDesc': 'Family Package',
          'amountCover': 50000,
          'termType': TipTermType.adss,
          'isActive': true,
        },
        <String, Object?>{
          'region': 13,
          'tippProductId': 9,
          'productCode': 'PHP 15T',
          'productDesc': 'PHP 15T',
          'amountCover': 15000,
          'termType': TipTermType.ap3,
          'isActive': true,
        },
        <String, Object?>{
          'region': 1,
          'tippProductId': 1,
          'productCode': 'P15',
          'productDesc': 'Plan 15',
          'amountCover': 15000,
          'termType': TipTermType.adss,
          'isActive': true,
        },
        <String, Object?>{
          'region': 13,
          'tippProductId': 99,
          'productCode': 'P99',
          'productDesc': 'Inactive Plan',
          'amountCover': 99000,
          'termType': TipTermType.adss,
          'isActive': false,
        },
        <String, Object?>{
          'region': 13,
          'tippProductId': 22,
          'productCode': 'PF-EL',
          'productDesc': 'EMERGENCY LOAN',
          'amountCover': null,
          'termType': TipTermType.lrpp,
          'isActive': true,
        },
      ]);
    });
  });

  test('getProducts filters by region and termType', () async {
    final products = await repository.getProducts(
      region: 13,
      termType: TipTermType.adss,
    );

    expect(
      products.map((product) => product.tippProductId),
      <int>[1, 8, 17],
    );
  });

  test('getAdssProducts requires amount cover and skips inactive rows',
      () async {
    final products = await repository.getAdssProducts(region: 13);

    expect(
      products.map((product) => product.productDesc),
      <String>['Plan 15', 'Plan 50', 'Family Package'],
    );
  });

  test('getProducts applies cover limits', () async {
    final products = await repository.getAdssProducts(
      region: 13,
      minAmountCover: 20000,
      maxAmountCover: 50000,
    );

    expect(
      products.map((product) => product.tippProductId),
      <int>[8, 17],
    );
  });

  test('findById requires region because ids repeat across regions', () async {
    final region13 = await repository.findById(
      region: 13,
      tippProductId: 1,
    );
    final region1 = await repository.findById(
      region: 1,
      tippProductId: 1,
    );

    expect(region13?.region, 13);
    expect(region1?.region, 1);
  });

  test('findByProductCode is case-insensitive', () async {
    final product = await repository.findByProductCode(
      region: 13,
      termType: TipTermType.adss,
      productCode: 'p15',
    );

    expect(product?.tippProductId, 1);
  });

  test('findByAmountCover prefers the lower tippProductId on ties', () async {
    final product = await repository.findByAmountCover(
      region: 13,
      termType: TipTermType.adss,
      amountCover: 50000,
    );

    expect(product?.tippProductId, 8);
    expect(product?.productDesc, 'Plan 50');
  });

  test('returns empty results for invalid region or termType', () async {
    expect(
      await repository.getProducts(region: 0, termType: TipTermType.adss),
      isEmpty,
    );
    expect(
      await repository.getProducts(region: 13, termType: 9),
      isEmpty,
    );
  });

  test('bundled asset fixture loads Region 13 ADSS plans', () async {
    final assetRepository = TipProductRepository.fromJsonLoader(() {
      return File('lib/data/tip_products_clean.json').readAsString();
    });

    final products = await assetRepository.getAdssProducts(region: 13);

    expect(products, isNotEmpty);
    expect(products.first.productDesc, 'Plan 15');
    expect(products.first.amountCover, 15000);
    expect(
      products.any((product) => product.productDesc == 'Plan 100'),
      isTrue,
    );
  });
}
