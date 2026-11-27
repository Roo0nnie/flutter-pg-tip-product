import 'package:flutter/services.dart';

import 'tip_product.dart';
import 'tip_product_data_source.dart';
import 'tip_term_type.dart';

/// Provides cached, offline lookups over the bundled tip-product catalog.
///
/// Use [getProducts] with the farmer's `farmers_address.region_no` and the
/// selected CLTI form term type to populate the coverage-plan dropdown. Premium
/// breakdown values still come from on-prem `clti_computation_adss` using
/// `Region`, selected [TipProduct.amountCover], and [TipProduct.termType].
final class TipProductRepository {
  /// Creates a repository backed by this package's bundled JSON asset.
  TipProductRepository({AssetBundle? assetBundle})
      : this._(
          TipProductDataSource(
            () => (assetBundle ?? rootBundle).loadString(_packageAssetPath),
          ),
        );

  /// Creates a repository with an injected JSON loader.
  ///
  /// Useful for tests and apps that manage their own trusted copy of the same
  /// data contract.
  TipProductRepository.fromJsonLoader(Future<String> Function() jsonLoader)
      : this._(TipProductDataSource(jsonLoader));

  TipProductRepository._(this._dataSource);

  static const _packageAssetPath =
      'packages/ph_tip_product/lib/data/tip_products_clean.json';

  final TipProductDataSource _dataSource;
  List<TipProduct>? _cachedProducts;
  Future<List<TipProduct>>? _loadInProgress;

  /// Returns products for an exact [region] and [termType].
  ///
  /// When [activeOnly] is `true` (default), inactive rows are omitted.
  /// When [requireAmountCover] is `true`, rows without a positive
  /// [TipProduct.amountCover] are omitted (typical for ADSS dropdowns).
  ///
  /// Optional [minAmountCover] / [maxAmountCover] keep only products whose
  /// cover falls in that inclusive range (for example CLTI validation limits).
  ///
  /// Results are sorted by amount cover (nulls last), then product id.
  Future<List<TipProduct>> getProducts({
    required int region,
    required int termType,
    bool activeOnly = true,
    bool requireAmountCover = false,
    int? minAmountCover,
    int? maxAmountCover,
  }) async {
    if (!_isValidRegion(region) || !TipTermType.isKnown(termType)) {
      return const <TipProduct>[];
    }

    final matches = <TipProduct>[];
    for (final product in await _loadProducts()) {
      if (product.region != region || product.termType != termType) {
        continue;
      }
      if (activeOnly && !product.isActive) {
        continue;
      }
      if (requireAmountCover && !product.hasAmountCover) {
        continue;
      }
      if (!_withinCoverLimits(product, minAmountCover, maxAmountCover)) {
        continue;
      }
      matches.add(product);
    }

    matches.sort(_compareProducts);
    return List<TipProduct>.unmodifiable(matches);
  }

  /// Convenience for ADSS (`termType` 1) coverage-plan dropdowns.
  ///
  /// Active rows with a positive amount cover are returned for [region].
  Future<List<TipProduct>> getAdssProducts({
    required int region,
    int? minAmountCover,
    int? maxAmountCover,
  }) {
    return getProducts(
      region: region,
      termType: TipTermType.adss,
      activeOnly: true,
      requireAmountCover: true,
      minAmountCover: minAmountCover,
      maxAmountCover: maxAmountCover,
    );
  }

  /// Resolves one product by exact [region] and [tippProductId].
  Future<TipProduct?> findById({
    required int region,
    required int tippProductId,
    bool activeOnly = true,
  }) async {
    if (!_isValidRegion(region) || tippProductId <= 0) {
      return null;
    }

    for (final product in await _loadProducts()) {
      if (product.region != region ||
          product.tippProductId != tippProductId) {
        continue;
      }
      if (activeOnly && !product.isActive) {
        continue;
      }
      return product;
    }
    return null;
  }

  /// Resolves one product by exact [region], [termType], and [productCode].
  ///
  /// Matching ignores surrounding whitespace and letter case.
  Future<TipProduct?> findByProductCode({
    required int region,
    required int termType,
    required String productCode,
    bool activeOnly = true,
  }) async {
    final codeKey = _normalizeCode(productCode);
    if (!_isValidRegion(region) ||
        !TipTermType.isKnown(termType) ||
        codeKey.isEmpty) {
      return null;
    }

    for (final product in await _loadProducts()) {
      if (product.region != region || product.termType != termType) {
        continue;
      }
      if (activeOnly && !product.isActive) {
        continue;
      }
      if (_normalizeCode(product.productCode) == codeKey) {
        return product;
      }
    }
    return null;
  }

  /// Resolves the first product matching [region], [termType], and cover.
  ///
  /// When multiple catalog rows share the same amount (for example Plan 50 and
  /// Family Package at `50000`), the lowest [TipProduct.tippProductId] wins.
  Future<TipProduct?> findByAmountCover({
    required int region,
    required int termType,
    required int amountCover,
    bool activeOnly = true,
  }) async {
    if (!_isValidRegion(region) ||
        !TipTermType.isKnown(termType) ||
        amountCover <= 0) {
      return null;
    }

    TipProduct? match;
    for (final product in await _loadProducts()) {
      if (product.region != region ||
          product.termType != termType ||
          product.amountCover != amountCover) {
        continue;
      }
      if (activeOnly && !product.isActive) {
        continue;
      }
      if (match == null || product.tippProductId < match.tippProductId) {
        match = product;
      }
    }
    return match;
  }

  Future<List<TipProduct>> _loadProducts() async {
    final cached = _cachedProducts;
    if (cached != null) {
      return cached;
    }

    final existingLoad = _loadInProgress;
    if (existingLoad != null) {
      return existingLoad;
    }

    final load = _dataSource.load();
    _loadInProgress = load;
    try {
      final products = await load;
      final immutable = List<TipProduct>.unmodifiable(products);
      _cachedProducts = immutable;
      return immutable;
    } finally {
      if (identical(_loadInProgress, load)) {
        _loadInProgress = null;
      }
    }
  }

  static bool _isValidRegion(int region) => region >= 1 && region <= 13;

  static bool _withinCoverLimits(
    TipProduct product,
    int? minAmountCover,
    int? maxAmountCover,
  ) {
    if (minAmountCover == null && maxAmountCover == null) {
      return true;
    }
    final amount = product.amountCover;
    if (amount == null) {
      return false;
    }
    if (minAmountCover != null && amount < minAmountCover) {
      return false;
    }
    if (maxAmountCover != null && amount > maxAmountCover) {
      return false;
    }
    return true;
  }

  static int _compareProducts(TipProduct left, TipProduct right) {
    final leftAmount = left.amountCover;
    final rightAmount = right.amountCover;
    if (leftAmount == null && rightAmount != null) return 1;
    if (leftAmount != null && rightAmount == null) return -1;
    if (leftAmount != null && rightAmount != null) {
      final byAmount = leftAmount.compareTo(rightAmount);
      if (byAmount != 0) return byAmount;
    }
    return left.tippProductId.compareTo(right.tippProductId);
  }

  static String _normalizeCode(String value) =>
      value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
}
