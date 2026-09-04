import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ph_crop_varieties/ph_crop_varieties.dart';

import '../tool/manual_variety_lookup.dart';

void main() {
  test('uses the variety name to resolve the exact matching variety ID',
      () async {
    final repository = CropVarietyRepository.fromJsonLoader(
      () async => jsonEncode(<Map<String, Object?>>[
        <String, Object?>{
          'varietyID': 420,
          'lineCode': 'CR',
          'varietyName': 'CORN 120 DAYS',
          'growthStage': 'days120',
          'Region': 1,
        },
        <String, Object?>{
          'varietyID': 406,
          'lineCode': 'CR',
          'varietyName': 'PSB Cn-01 (USMARC 104)',
          'growthStage': 'days120',
          'Region': 1,
        },
      ]),
    );

    final selected = await lookupSpecificVariety(
      repository: repository,
      lineCode: 'CR',
      region: 1,
      growthStage: 'days120',
      varietyName: 'PSB Cn-01 (USMARC 104)',
    );

    expect(selected.varietyId, 406);
  });
}
