# PCV-001: Build the Philippine crop-variety lookup package

- **Status:** Implemented and verified on 2026-09-03
- **Type:** Flutter package and offline reference data
- **Target folder:** `D:\projects\flutter-pg-crop-varieties`
- **Source data:** `lib/data/varieties_clean.json`
- **Reference only:** `D:\projects\flutter-pg-address-finder-lib`
- **Future consumer, reference only:** `D:\projects\pcic_mobile_portal_insurance`

## User story

As a farmer applying for RCCR insurance, I need to see the rice or corn varieties applicable to my selected farm's region, crop line code, and growth stage so that the application retains the exact variety ID required by the on-premises PABS API.

## Problem

The Farmers App currently uses a small hard-coded variety list containing only generic day values such as `RICE100DAYS` and `CORN 120 DAYS`. When the selection changes, `lot.pabsVarietyId` is cleared. The request sends `varietyId` only when that field is populated, while the backend ultimately forwards the stored ID to on-premises PABS.

The package must replace that future lookup source with the supplied offline JSON data. This ticket creates the reusable package only. It does not change the Farmers App, backend, database, or on-premises service.

## Approved lookup contract

### Filter key

Use all three values to obtain the list shown to the farmer:

- `lineCode`, such as `RC` for rice or `CR` for corn
- `region`, using the integer stored in the JSON
- `growthStage`, such as `days100`, `days110`, `days120`, or `days130`

This key identifies a list, not a single variety ID.

### Exact selection key

Use all four values to resolve the farmer's selected variety:

- `lineCode`
- `region`
- `growthStage`
- `varietyName`

The result is a `CropVariety` object whose `varietyId` is the authoritative value for the future on-premises payload.

### Duplicate rules

- The same `varietyId` may legitimately appear in multiple regions, growth stages, or records.
- Do not require `varietyId` to be globally unique.
- Collapse only completely identical records with the same normalized line code, region, growth stage, trimmed variety name, and variety ID so the dropdown does not display the same choice twice.
- Do not combine records merely because they share a variety ID.
- Treat the same exact selection key mapping to different IDs as ambiguous source data. The package must report that conflict rather than choose an arbitrary ID.

### Region rules

- Preserve every JSON `Region` value exactly as supplied.
- Do not reinterpret any Region 1 block as Region 10.
- Region 10 currently has no supplied records and must return an empty list.
- Newly added Region 10 records must become available through the same lookup without a region-remapping code change.

## Verified data example

For this query:

```text
lineCode: CR
region: 1
growthStage: days120
```

the returned list must include:

```text
varietyName: PSB Cn-01 (USMARC 104)
varietyId: 406
```

The same variety ID is also valid for Region 13 with `CR` and `days120`. Selecting that variety in either region must retain and expose ID `406`.

## Package design

Use the existing `ph_address_finder` package as the local structural reference. The proposed pub package name is `ph_crop_varieties`, with a single public library and implementation details under `lib/src`.

```text
flutter-pg-crop-varieties/
|-- lib/
|   |-- ph_crop_varieties.dart
|   |-- data/
|   |   `-- varieties_clean.json
|   `-- src/
|       |-- crop_variety.dart
|       |-- crop_variety_data_exception.dart
|       |-- crop_variety_data_source.dart
|       `-- crop_variety_repository.dart
|-- test/
|   |-- crop_variety_data_test.dart
|   `-- crop_variety_repository_test.dart
|-- example/
|   `-- main.dart
|-- pubspec.yaml
|-- README.md
|-- CHANGELOG.md
|-- LICENSE
`-- analysis_options.yaml
```

The default data source must load the packaged asset through Flutter's asset bundle using the dependency-safe package asset path. Tests must be able to inject source JSON without depending on a consumer application's root bundle. Parsed and indexed data should be cached after the first successful load.

## Public model

`CropVariety` must expose immutable typed fields:

```dart
class CropVariety {
  final int varietyId;
  final String lineCode;
  final String varietyName;
  final String? growthStage;
  final int region;
}
```

`growthStage` remains nullable in the model because the supplied source contains records without a growth-stage value. A lookup requiring a concrete growth stage will not match those records.

## Public lookup API

The public API must provide the equivalent of:

```dart
Future<List<CropVariety>> getVarieties({
  required String lineCode,
  required int region,
  required String growthStage,
});

Future<CropVariety?> findVariety({
  required String lineCode,
  required int region,
  required String growthStage,
  required String varietyName,
});
```

Behavior:

- Trim and compare `lineCode` case-insensitively so source values such as `"RC "` match `RC`.
- Trim outer whitespace from lookup values without changing the source's meaningful display text.
- Match `region` as an exact integer; no fallback or inferred region is allowed.
- Match `growthStage` as its exact normalized data value.
- Sort returned varieties deterministically by display name and then variety ID.
- Return an immutable empty list when no records match.
- Return `null` when an exact selected variety is not found.
- Throw a documented `CropVarietyDataException` when the asset is invalid, a required field has an invalid type, or the exact selection being resolved maps to conflicting IDs. Conflicts under unrelated filter keys must not prevent valid lookups.

The package must not make network requests or send data to PABS itself. Its responsibility is to return the correct typed selection, including the ID that the Farmers App will later place in its existing request payload.

## Source-data cleanup

As part of implementation:

1. Remove the currently commented-out record block from `lib/data/varieties_clean.json` so the asset is valid standard JSON.
2. Do not renumber, reassign, or synthesize regions or variety IDs.
3. Do not change valid source records merely to make IDs globally unique.
4. Add a test that decodes the complete asset with `jsonDecode`.
5. Avoid assertions against the total row count because additional source records, including Region 10, will be added later.

## Future Farmers App usage

Document this future flow in the package README and example, but do not edit the insurance repository in this ticket:

1. Convert the selected crop to its PABS line code: rice to `RC`, corn to `CR`.
2. Obtain the region from the farmer's selected approved farm using the application's existing region resolution.
3. Use the selected growth stage and call `getVarieties` with the line code, region, and growth stage.
4. Display the returned variety names.
5. Keep the selected `CropVariety` object rather than re-deriving its ID from the name alone.
6. Assign `selected.varietyName` to the form's variety value and `selected.varietyId` to `lot.pabsVarietyId`.
7. Submit the existing `varietyId` field. The backend already prioritizes a valid mobile-provided ID and forwards the stored value in the PABS payload.

This future integration must remove reliance on the current generic `_getVarietyCodes()` list for the actual variety selection. Backend name-based fallback mappings are not an authoritative replacement for the package's selected ID.

## Required tests

### Asset and parsing

- The cleaned asset is valid JSON.
- All decoded objects preserve their source ID, line code, variety name, growth stage, and region.
- A trailing-space line code such as `RC ` is queryable as `RC`.
- Nullable growth stages can be parsed without matching a concrete-stage lookup.
- Malformed records return a clear package data error.

### Filtering and selection

- `CR + Region 1 + days120` returns the complete applicable list.
- Selecting `PSB Cn-01 (USMARC 104)` from that list returns variety ID `406`.
- `CR + Region 13 + days120 + PSB Cn-01 (USMARC 104)` also returns variety ID `406`.
- Duplicate ID `406` across Regions 1 and 13 is accepted.
- Completely identical Region 1 records for ID `406` appear only once in the returned list.
- Other distinct varieties under `CR + Region 1 + days120` remain available; the service does not assume the three-part filter maps directly to ID `406`.
- Region 10 returns an empty list with the current dataset.
- An unknown variety name returns `null`.
- An unknown line code, region, or growth stage returns an empty list.
- Resolving a fixture in which the same four-part exact selection key maps to different IDs produces `CropVarietyDataException`; unrelated conflicting keys do not disable valid selections.

### Example

The example must demonstrate:

```dart
final varieties = await repository.getVarieties(
  lineCode: 'CR',
  region: 1,
  growthStage: 'days120',
);

final selected = await repository.findVariety(
  lineCode: 'CR',
  region: 1,
  growthStage: 'days120',
  varietyName: 'PSB Cn-01 (USMARC 104)',
);

// The future Farmers App payload uses selected?.varietyId, which is 406.
```

## Pub package requirements

- Declare the JSON file under `flutter.assets` in `pubspec.yaml`.
- Provide package metadata, supported Dart/Flutter SDK constraints, repository links when available, and an initial semantic version.
- Export only the intended model, repository/service, and documented exceptions from `lib/ph_crop_varieties.dart`.
- Include installation and API examples in the README.
- Include the required license and changelog files.
- Run `dart pub publish --dry-run`; publishing to pub.dev is not part of this ticket unless separately authorized.

## Acceptance criteria

- [x] The package can be added as a Flutter dependency and load its own bundled JSON asset offline.
- [x] The JSON contains no comments and passes standard JSON decoding.
- [x] Filtering is based on exact region plus normalized line code and growth stage.
- [x] Exact selection includes the selected variety name and returns its source variety ID.
- [x] Valid duplicate IDs across regions, stages, or distinct records are preserved.
- [x] Completely identical records are deduplicated only in lookup results.
- [x] Region values are never remapped; the existing second Region 1 block remains Region 1.
- [x] Region 10 returns no results until Region 10 data exists.
- [x] The Region 1 and Region 13 ID `406` scenarios pass.
- [x] The example demonstrates obtaining ID `406` from the selected typed variety.
- [x] `dart format --set-exit-if-changed .` passes.
- [x] `flutter analyze` passes.
- [x] `flutter test` passes.
- [x] `dart pub publish --dry-run` passes without publishing.
- [x] No files in `flutter-pg-address-finder-lib` or `pcic_mobile_portal_insurance` are modified.

## Out of scope

- Adding the dependency to the Farmers App
- Changing the RCCR screens or dropdowns
- Changing backend fallback maps, DTOs, persistence, or PABS submission code
- Editing or fabricating Region 10 data
- Publishing the package to pub.dev
- Changing either reference repository

## Implementation notes from the reference analysis

- `ph_address_finder` demonstrates the desired Flutter package shape: public export library, bundled assets, offline services, tests, example, and pub metadata.
- The Farmers App already depends on `ph_address_finder` from pub.dev, so a published `ph_crop_varieties` package can follow the same dependency pattern later.
- RCCR currently clears `lot.pabsVarietyId` when the generic variety value changes and conditionally includes that ID in preview and submission payloads.
- The backend prefers a positive `firstFarmLot.varietyId`, persists it, and later sends the stored `application.varietyId` to on-premises PABS together with the resolved region and line code.

These integration observations define how the package will be consumed later; they do not authorize changes outside the target package folder.
