import 'package:flutter/widgets.dart';
import 'package:ph_tip_product/ph_tip_product.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = TipProductRepository();

  // Farmer address region_no = 13, selected CLTI form = ADSS (termType 1).
  final plans = await repository.getAdssProducts(region: 13);

  for (final plan in plans) {
    // ignore: avoid_print
    print(
      '${plan.productDesc} '
      '(id=${plan.tippProductId}, amountCover=${plan.amountCover})',
    );
  }

  final selected = plans.first;
  // Send these three fields to on-prem POST /api/clti_computation_adss:
  // ignore: avoid_print
  print(
    'compute payload => '
    'Region=${selected.region}, '
    'AmountOfCover=${selected.amountCover}, '
    'TermType=${selected.termType}',
  );
}
