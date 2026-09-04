import 'package:ph_crop_varieties/ph_crop_varieties.dart';

Future<CropVariety> lookupSpecificVariety({
  required CropVarietyRepository repository,
  required String lineCode,
  required int region,
  required String growthStage,
  required String varietyName,
}) async {
  final selected = await repository.findVariety(
    lineCode: lineCode,
    region: region,
    growthStage: growthStage,
    varietyName: varietyName,
  );

  if (selected == null) {
    throw StateError(
      'No crop variety matched lineCode "$lineCode", Region $region, '
      'growthStage "$growthStage", and varietyName "$varietyName".',
    );
  }

  return selected;
}
