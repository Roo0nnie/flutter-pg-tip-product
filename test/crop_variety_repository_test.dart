import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ph_crop_varieties/ph_crop_varieties.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CropVarietyRepository fixtures', () {
    test('discovers valid growth stages in numeric day order', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 1,
          lineCode: 'RC',
          varietyName: 'LATE',
          growthStage: ' DAYS135 ',
          region: 3,
        ),
        _record(
          varietyId: 2,
          lineCode: ' rc ',
          varietyName: 'EARLY',
          growthStage: 'days100',
          region: 3,
        ),
        _record(
          varietyId: 3,
          lineCode: 'RC',
          varietyName: 'MIDDLE',
          growthStage: 'days114',
          region: 3,
        ),
        _record(
          varietyId: 4,
          lineCode: 'RC',
          varietyName: 'DUPLICATE STAGE',
          growthStage: 'DAYS100',
          region: 3,
        ),
        _record(
          varietyId: 5,
          lineCode: 'RC',
          varietyName: 'MISSING STAGE',
          growthStage: null,
          region: 3,
        ),
        _record(
          varietyId: 6,
          lineCode: 'RC',
          varietyName: 'INVALID STAGE',
          growthStage: 'seedling',
          region: 3,
        ),
        _record(
          varietyId: 7,
          lineCode: 'RC',
          varietyName: 'OTHER REGION',
          growthStage: 'days120',
          region: 4,
        ),
      ]);

      final stages = await repository.getGrowthStages(
        lineCode: ' rc ',
        region: 3,
      );

      expect(stages, orderedEquals(<String>['days100', 'days114', 'days135']));
      expect(() => stages.add('days180'), throwsUnsupportedError);
    });

    test('returns no growth stages for a region without records', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
      ]);

      final stages = await repository.getGrowthStages(
        lineCode: 'CR',
        region: 10,
      );

      expect(stages, isEmpty);
    });

    test('filters normalized keys, removes exact duplicates, and sorts',
        () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
        _record(
          varietyId: 406,
          lineCode: ' cr ',
          varietyName: ' PSB Cn-01 (USMARC 104) ',
          growthStage: ' DAYS120 ',
          region: 1,
        ),
        _record(
          varietyId: 489,
          lineCode: 'CR',
          varietyName: 'HYBRID',
          growthStage: 'days120',
          region: 1,
        ),
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 13,
        ),
        _record(
          varietyId: 700,
          lineCode: 'CR',
          varietyName: 'NO STAGE',
          growthStage: null,
          region: 1,
        ),
      ]);

      final matches = await repository.getVarieties(
        lineCode: ' cr ',
        region: 1,
        growthStage: ' DAYS120 ',
      );

      expect(
        matches.map((variety) => variety.varietyName),
        orderedEquals(<String>['HYBRID', 'PSB Cn-01 (USMARC 104)']),
      );
      expect(matches.map((variety) => variety.varietyId), <int>[489, 406]);
      expect(
        () => matches.add(
          const CropVariety(
            varietyId: 999,
            lineCode: 'CR',
            varietyName: 'MUTATION',
            growthStage: 'days120',
            region: 1,
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('keeps distinct choices that share a variety ID', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'FIRST CHOICE',
          growthStage: 'days120',
          region: 1,
        ),
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'SECOND CHOICE',
          growthStage: 'days120',
          region: 1,
        ),
      ]);

      final matches = await repository.getVarieties(
        lineCode: 'CR',
        region: 1,
        growthStage: 'days120',
      );

      expect(matches, hasLength(2));
      expect(matches.every((variety) => variety.varietyId == 406), isTrue);
    });

    test('returns an empty immutable list for an unknown filter', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
      ]);

      final matches = await repository.getVarieties(
        lineCode: 'CR',
        region: 10,
        growthStage: 'days120',
      );

      expect(matches, isEmpty);
      expect(
        () => matches.add(
          const CropVariety(
            varietyId: 406,
            lineCode: 'CR',
            varietyName: 'PSB Cn-01 (USMARC 104)',
            growthStage: 'days120',
            region: 10,
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('finds the selected variety using normalized text', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
      ]);

      final selected = await repository.findVariety(
        lineCode: 'cr',
        region: 1,
        growthStage: 'DAYS120',
        varietyName: ' psb cn-01 (usmarc 104) ',
      );

      expect(selected?.varietyId, 406);
    });

    test('returns null when the selected variety is absent', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
      ]);

      final selected = await repository.findVariety(
        lineCode: 'CR',
        region: 1,
        growthStage: 'days120',
        varietyName: 'UNKNOWN',
      );

      expect(selected, isNull);
    });

    test('rejects only the ambiguous exact selection being resolved', () async {
      final repository = _repository(<Map<String, Object?>>[
        _record(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
        _record(
          varietyId: 226,
          lineCode: 'HV',
          varietyName: 'SPINACH',
          growthStage: 'days100',
          region: 1,
        ),
        _record(
          varietyId: 497,
          lineCode: 'HV',
          varietyName: 'spinach',
          growthStage: 'days100',
          region: 1,
        ),
      ]);

      final validSelection = await repository.findVariety(
        lineCode: 'CR',
        region: 1,
        growthStage: 'days120',
        varietyName: 'PSB Cn-01 (USMARC 104)',
      );
      expect(validSelection?.varietyId, 406);

      await expectLater(
        repository.findVariety(
          lineCode: 'HV',
          region: 1,
          growthStage: 'days100',
          varietyName: 'SPINACH',
        ),
        throwsA(
          isA<CropVarietyDataException>()
              .having(
                (error) => error.message,
                'message',
                contains('ambiguous'),
              )
              .having(
                (error) => error.message,
                'message',
                contains('226, 497'),
              ),
        ),
      );
    });

    test('caches data after a successful load', () async {
      var loadCount = 0;
      final repository = CropVarietyRepository.fromJsonLoader(() async {
        loadCount++;
        return jsonEncode(<Map<String, Object?>>[
          _record(
            varietyId: 406,
            lineCode: 'CR',
            varietyName: 'PSB Cn-01 (USMARC 104)',
            growthStage: 'days120',
            region: 1,
          ),
        ]);
      });

      await Future.wait(<Future<Object?>>[
        repository.getVarieties(
          lineCode: 'CR',
          region: 1,
          growthStage: 'days120',
        ),
        repository.findVariety(
          lineCode: 'CR',
          region: 1,
          growthStage: 'days120',
          varietyName: 'PSB Cn-01 (USMARC 104)',
        ),
      ]);
      await repository.getVarieties(
        lineCode: 'CR',
        region: 13,
        growthStage: 'days120',
      );

      expect(loadCount, 1);
    });

    test('allows a retry after a failed load', () async {
      var loadCount = 0;
      final repository = CropVarietyRepository.fromJsonLoader(() async {
        loadCount++;
        if (loadCount == 1) {
          throw StateError('temporary read failure');
        }
        return jsonEncode(<Map<String, Object?>>[
          _record(
            varietyId: 406,
            lineCode: 'CR',
            varietyName: 'PSB Cn-01 (USMARC 104)',
            growthStage: 'days120',
            region: 1,
          ),
        ]);
      });

      await expectLater(
        repository.getVarieties(
          lineCode: 'CR',
          region: 1,
          growthStage: 'days120',
        ),
        throwsA(isA<CropVarietyDataException>()),
      );

      final matches = await repository.getVarieties(
        lineCode: 'CR',
        region: 1,
        growthStage: 'days120',
      );

      expect(matches.single.varietyId, 406);
      expect(loadCount, 2);
    });
  });

  group('bundled production data', () {
    test('discovers no growth stages for Region 10', () async {
      final repository = CropVarietyRepository();

      final stages = await repository.getGrowthStages(
        lineCode: 'RC',
        region: 10,
      );

      expect(stages, isEmpty);
    });

    test('resolves ID 406 for Regions 1 and 13', () async {
      final repository = CropVarietyRepository();

      final region1 = await repository.findVariety(
        lineCode: 'CR',
        region: 1,
        growthStage: 'days120',
        varietyName: 'PSB Cn-01 (USMARC 104)',
      );
      final region13 = await repository.findVariety(
        lineCode: 'CR',
        region: 13,
        growthStage: 'days120',
        varietyName: 'PSB Cn-01 (USMARC 104)',
      );

      expect(region1?.varietyId, 406);
      expect(region13?.varietyId, 406);
    });

    test('deduplicates the repeated Region 1 ID 406 choice', () async {
      final repository = CropVarietyRepository();

      final matches = await repository.getVarieties(
        lineCode: 'CR',
        region: 1,
        growthStage: 'days120',
      );

      expect(
        matches.where(
          (variety) =>
              variety.varietyId == 406 &&
              variety.varietyName.trim() == 'PSB Cn-01 (USMARC 104)',
        ),
        hasLength(1),
      );
      expect(matches.any((variety) => variety.varietyId == 420), isTrue);
    });

    test('returns no Region 10 records from the current source', () async {
      final repository = CropVarietyRepository();

      final matches = await repository.getVarieties(
        lineCode: 'CR',
        region: 10,
        growthStage: 'days120',
      );

      expect(matches, isEmpty);
    });
  });
}

CropVarietyRepository _repository(List<Map<String, Object?>> records) {
  return CropVarietyRepository.fromJsonLoader(
    () async => jsonEncode(records),
  );
}

Map<String, Object?> _record({
  required int varietyId,
  required String lineCode,
  required String varietyName,
  required String? growthStage,
  required int region,
}) {
  return <String, Object?>{
    'varietyID': varietyId,
    'lineCode': lineCode,
    'varietyName': varietyName,
    'growthStage': growthStage,
    'Region': region,
  };
}
