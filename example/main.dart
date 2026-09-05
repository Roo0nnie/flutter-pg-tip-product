import 'package:flutter/widgets.dart';
import 'package:ph_crop_varieties/ph_crop_varieties.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const lineCode = 'CR';
  const region = 1;
  const growthStage = 'days120';
  const varietyName = 'PSB Cn-01 (USMARC 104)';

  final repository = CropVarietyRepository();
  final growthStages = await repository.getGrowthStages(
    lineCode: lineCode,
    region: region,
  );
  if (!growthStages.contains(growthStage)) {
    throw StateError('The growth stage is unavailable for this region.');
  }

  final selected = await repository.findVariety(
    lineCode: lineCode,
    region: region,
    growthStage: growthStage,
    varietyName: varietyName,
  );

  if (selected == null) {
    throw StateError('No crop variety matched all four lookup parameters.');
  }

  debugPrint('Resolved ${selected.varietyName} to varietyId '
      '${selected.varietyId}.');
}
