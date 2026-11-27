import 'tip_product_data_exception.dart';

/// One TIPP/CLTI product row from the bundled reference data.
final class TipProduct {
  const TipProduct({
    required this.region,
    required this.tippProductId,
    required this.productCode,
    required this.productDesc,
    required this.amountCover,
    required this.termType,
    required this.isActive,
  });

  /// Exact numeric region (`1`–`13`, where `13` is Region 3A).
  ///
  /// Match this against `farmers_address.region_no`.
  final int region;

  /// Catalog product id within a region.
  ///
  /// The same id may appear in multiple regions for equivalent plans.
  final int tippProductId;

  /// Short product code such as `P15` or `PHP 15T`.
  final String productCode;

  /// Farmer-facing label such as `Plan 15`.
  final String productDesc;

  /// Cover amount used as on-prem `AmountOfCover`, or `null` when unset.
  final int? amountCover;

  /// Product line: `1` ADSS, `2` AP3, `3` LRPP.
  final int termType;

  /// Whether the catalog marks this row as active.
  final bool isActive;

  /// `true` when [amountCover] is a positive cover amount.
  bool get hasAmountCover => amountCover != null && amountCover! > 0;

  /// Creates a typed product while preserving valid source values.
  factory TipProduct.fromJson(Map<String, Object?> json) {
    final region = json['region'];
    if (region is! int || region < 1 || region > 13) {
      throw const TipProductDataException(
        'Field "region" must be an integer from 1 through 13.',
      );
    }

    final tippProductId = json['tippProductId'];
    if (tippProductId is! int || tippProductId <= 0) {
      throw const TipProductDataException(
        'Field "tippProductId" must be a positive integer.',
      );
    }

    final productCode = json['productCode'];
    if (productCode is! String || productCode.trim().isEmpty) {
      throw const TipProductDataException(
        'Field "productCode" must be a non-empty string.',
      );
    }

    final productDesc = json['productDesc'];
    if (productDesc is! String || productDesc.trim().isEmpty) {
      throw const TipProductDataException(
        'Field "productDesc" must be a non-empty string.',
      );
    }

    final amountCover = json['amountCover'];
    if (amountCover != null && (amountCover is! int || amountCover < 0)) {
      throw const TipProductDataException(
        'Field "amountCover" must be a non-negative integer or null.',
      );
    }

    final termType = json['termType'];
    if (termType is! int || termType < 1 || termType > 3) {
      throw const TipProductDataException(
        'Field "termType" must be an integer from 1 through 3.',
      );
    }

    final isActive = json['isActive'];
    if (isActive is! bool) {
      throw const TipProductDataException(
        'Field "isActive" must be a boolean.',
      );
    }

    return TipProduct(
      region: region,
      tippProductId: tippProductId,
      productCode: productCode,
      productDesc: productDesc,
      amountCover: amountCover as int?,
      termType: termType,
      isActive: isActive,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TipProduct &&
            other.region == region &&
            other.tippProductId == tippProductId &&
            other.productCode == productCode &&
            other.productDesc == productDesc &&
            other.amountCover == amountCover &&
            other.termType == termType &&
            other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(
        region,
        tippProductId,
        productCode,
        productDesc,
        amountCover,
        termType,
        isActive,
      );

  @override
  String toString() {
    return 'TipProduct('
        'region: $region, '
        'tippProductId: $tippProductId, '
        'productCode: $productCode, '
        'productDesc: $productDesc, '
        'amountCover: $amountCover, '
        'termType: $termType, '
        'isActive: $isActive)';
  }
}
