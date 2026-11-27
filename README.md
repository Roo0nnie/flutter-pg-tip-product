# ph_tip_product

Offline Flutter lookups for PCIC TIPP/CLTI products using the bundled catalog.

Filter by the farmer's exact region (`farmers_address.region_no`) and the
selected application form term type:

| Form | `termType` |
|------|------------|
| ADSS | `1` (`TipTermType.adss`) |
| AP3  | `2` (`TipTermType.ap3`) |
| LRPP | `3` (`TipTermType.lrpp`) |

This package supplies the **coverage plan catalog** for dropdowns. Premium
breakdown values (Gross / Net / Basic / Tax / Total) still come from on-prem
`POST /api/clti_computation_adss` with:

```json
{
  "Region": 13,
  "AmountOfCover": 15000,
  "TermType": 1
}
```

## Features

- Works offline with a bundled JSON asset
- Filters by exact region (`1`–`13`) and term type
- ADSS helper that keeps only active rows with a positive amount cover
- Optional min/max amount-cover filtering (for CLTI validation limits)
- Resolves selections by product id, product code, or amount cover
- Caches parsed data after the first successful load
- Reports malformed catalog data explicitly

## Installation

```yaml
dependencies:
  ph_tip_product: ^0.1.0
```

```dart
import 'package:ph_tip_product/ph_tip_product.dart';
```

## Basic usage

```dart
final repository = TipProductRepository();

// Farmer region_no from farmers_address, form = ADSS.
final plans = await repository.getAdssProducts(region: 13);

final selected = await repository.findById(
  region: 13,
  tippProductId: plans.first.tippProductId,
);

// Then call on-prem premium computation with:
// Region: selected.region
// AmountOfCover: selected.amountCover
// TermType: selected.termType
```

Generic lookup:

```dart
final ap3Plans = await repository.getProducts(
  region: 13,
  termType: TipTermType.ap3,
);

final limited = await repository.getAdssProducts(
  region: 13,
  minAmountCover: 15000,
  maxAmountCover: 50000,
);
```

## Notes

- The same `tippProductId` can exist in multiple regions. Always look up with
  both `region` and id.
- Some ADSS rows share the same `amountCover` (for example Plan 50 and Family
  Package at `50000`). Prefer `findById` after the farmer selects a dropdown
  row. `findByAmountCover` returns the lowest matching id.
- LRPP rows may have a `null` `amountCover`.

## License

MIT
