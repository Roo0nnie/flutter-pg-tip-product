import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ph_crop_varieties/ph_crop_varieties.dart';

import 'manual_variety_lookup.dart';

const _lineCode = String.fromEnvironment('LINE_CODE');
const _regionText = String.fromEnvironment('REGION');
const _growthStage = String.fromEnvironment('GROWTH_STAGE');
const _varietyName = String.fromEnvironment('VARIETY_NAME');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('manually resolves a variety ID from all four lookup parameters',
      () async {
    final missingParameters = <String>[
      if (_lineCode.trim().isEmpty) 'LINE_CODE',
      if (_regionText.trim().isEmpty) 'REGION',
      if (_growthStage.trim().isEmpty) 'GROWTH_STAGE',
      if (_varietyName.trim().isEmpty) 'VARIETY_NAME',
    ];
    if (missingParameters.isNotEmpty) {
      fail(
        'Missing --dart-define values: ${missingParameters.join(', ')}. '
        'See README.md for the complete manual lookup command.',
      );
    }

    final region = int.tryParse(_regionText);
    if (region == null || region < 1 || region > 13) {
      fail('REGION must be an integer from 1 through 13.');
    }

    final selected = await lookupSpecificVariety(
      repository: CropVarietyRepository(),
      lineCode: _lineCode,
      region: region,
      growthStage: _growthStage,
      varietyName: _varietyName,
    );

    debugPrint('Resolved crop variety:');
    debugPrint('  lineCode: ${selected.lineCode}');
    debugPrint('  region: ${selected.region}');
    debugPrint('  growthStage: ${selected.growthStage}');
    debugPrint('  varietyName: ${selected.varietyName}');
    debugPrint('  varietyId: ${selected.varietyId}');
  });
}
