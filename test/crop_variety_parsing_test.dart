import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ph_crop_varieties/ph_crop_varieties.dart';
import 'package:ph_crop_varieties/src/crop_variety_data_source.dart';

void main() {
  group('CropVariety.fromJson', () {
    test('preserves a valid source record', () {
      final variety = CropVariety.fromJson(<String, Object?>{
        'varietyID': 406,
        'lineCode': 'CR',
        'varietyName': 'PSB Cn-01 (USMARC 104)',
        'growthStage': 'days120',
        'Region': 1,
      });

      expect(
        variety,
        const CropVariety(
          varietyId: 406,
          lineCode: 'CR',
          varietyName: 'PSB Cn-01 (USMARC 104)',
          growthStage: 'days120',
          region: 1,
        ),
      );
    });

    test('preserves a null growth stage', () {
      final variety = CropVariety.fromJson(<String, Object?>{
        'varietyID': 700,
        'lineCode': 'RC',
        'varietyName': 'UNCLASSIFIED RICE',
        'growthStage': null,
        'Region': 2,
      });

      expect(variety.growthStage, isNull);
    });

    for (final invalidField in <({
      String field,
      Object? value,
      String expectedMessage,
    })>[
      (
        field: 'varietyID',
        value: '406',
        expectedMessage: 'varietyID',
      ),
      (field: 'varietyID', value: 0, expectedMessage: 'varietyID'),
      (field: 'lineCode', value: '', expectedMessage: 'lineCode'),
      (field: 'lineCode', value: 12, expectedMessage: 'lineCode'),
      (field: 'varietyName', value: ' ', expectedMessage: 'varietyName'),
      (field: 'varietyName', value: 12, expectedMessage: 'varietyName'),
      (field: 'growthStage', value: 120, expectedMessage: 'growthStage'),
      (field: 'Region', value: '1', expectedMessage: 'Region'),
      (field: 'Region', value: 0, expectedMessage: 'Region'),
      (field: 'Region', value: 14, expectedMessage: 'Region'),
    ]) {
      test('rejects invalid ${invalidField.field}', () {
        final json = <String, Object?>{
          'varietyID': 406,
          'lineCode': 'CR',
          'varietyName': 'PSB Cn-01 (USMARC 104)',
          'growthStage': 'days120',
          'Region': 1,
        };
        json[invalidField.field] = invalidField.value;

        expect(
          () => CropVariety.fromJson(json),
          throwsA(
            isA<CropVarietyDataException>().having(
              (error) => error.message,
              'message',
              contains(invalidField.expectedMessage),
            ),
          ),
        );
      });
    }
  });

  group('CropVarietyDataSource', () {
    test('decodes a valid JSON list', () async {
      final source = CropVarietyDataSource(
        () async => jsonEncode(<Object?>[
          <String, Object?>{
            'varietyID': 406,
            'lineCode': 'CR',
            'varietyName': 'PSB Cn-01 (USMARC 104)',
            'growthStage': 'days120',
            'Region': 1,
          },
        ]),
      );

      final varieties = await source.load();

      expect(varieties, hasLength(1));
      expect(varieties.single.varietyId, 406);
    });

    test('rejects malformed JSON', () async {
      final source = CropVarietyDataSource(() async => '[// invalid]');

      await expectLater(
        source.load(),
        throwsA(
          isA<CropVarietyDataException>().having(
            (error) => error.message,
            'message',
            contains('valid JSON'),
          ),
        ),
      );
    });

    test('rejects a non-list root', () async {
      final source = CropVarietyDataSource(() async => '{}');

      await expectLater(
        source.load(),
        throwsA(
          isA<CropVarietyDataException>().having(
            (error) => error.message,
            'message',
            contains('JSON list'),
          ),
        ),
      );
    });

    test('rejects a non-object row and identifies its index', () async {
      final source = CropVarietyDataSource(() async => '[null]');

      await expectLater(
        source.load(),
        throwsA(
          isA<CropVarietyDataException>()
              .having(
                (error) => error.message,
                'message',
                contains('Record 0'),
              )
              .having(
                (error) => error.message,
                'message',
                contains('JSON object'),
              ),
        ),
      );
    });

    test('identifies the index and field of an invalid record', () async {
      final source = CropVarietyDataSource(
        () async => jsonEncode(<Object?>[
          <String, Object?>{
            'varietyID': 406,
            'lineCode': 'CR',
            'varietyName': 'PSB Cn-01 (USMARC 104)',
            'growthStage': 'days120',
            'Region': 'one',
          },
        ]),
      );

      await expectLater(
        source.load(),
        throwsA(
          isA<CropVarietyDataException>()
              .having(
                (error) => error.message,
                'message',
                contains('Record 0'),
              )
              .having(
                (error) => error.message,
                'message',
                contains('Region'),
              ),
        ),
      );
    });

    test('wraps asset loader failures', () async {
      final source = CropVarietyDataSource(
        () async => throw StateError('asset unavailable'),
      );

      await expectLater(
        source.load(),
        throwsA(
          isA<CropVarietyDataException>().having(
            (error) => error.message,
            'message',
            contains('load crop variety data'),
          ),
        ),
      );
    });
  });
}
