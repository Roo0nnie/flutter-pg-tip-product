# Philippine Crop Varieties Package Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an offline Flutter package that filters the supplied crop-variety data by line code, region, and growth stage, then returns the exact selected variety ID for future PABS submission.

**Architecture:** A package-scoped asset data source strictly decodes `varieties_clean.json` into immutable `CropVariety` records. `CropVarietyRepository` caches the successfully parsed data, normalizes lookup keys, rejects an ambiguous exact selection when that selection is requested, deduplicates only identical choices, and exposes filter and exact-selection methods.

**Tech Stack:** Dart 3.4+, Flutter 3+, `dart:convert`, Flutter `AssetBundle`, `flutter_test`, and `flutter_lints`.

**Spec:** `docs/tickets/001-build-ph-crop-varieties-package.md`

**Execution status:** Completed and verified on 2026-09-03.

## Global Constraints

- Modify only `D:\projects\flutter-pg-crop-varieties`.
- Do not modify or add the dependency to `flutter-pg-address-finder-lib` or `pcic_mobile_portal_insurance`.
- Preserve every source region and variety ID; never reinterpret Region 1 as Region 10.
- Permit duplicate IDs across records and deduplicate only records identical under normalized line code, exact region, normalized growth stage, trimmed variety name, and ID.
- Region 10 returns an empty list until Region 10 records are added.
- Do not publish to pub.dev; run only the publish dry run.
- The target directory is not a Git repository, so commit steps are intentionally omitted.

---

### Task 1: Scaffold the Flutter package and make the source asset valid

**Files:**
- Create: `pubspec.yaml`
- Create: `analysis_options.yaml`
- Create: `test/crop_variety_asset_test.dart`
- Modify: `lib/data/varieties_clean.json:7107`

**Interfaces:**
- Consumes: the supplied JSON array at `lib/data/varieties_clean.json`.
- Produces: a valid Flutter package manifest and standard JSON asset for later parsing.

- [x] **Step 1: Create the package manifest and lint configuration**

Use package name `ph_crop_varieties`, version `0.1.0`, SDK constraint `>=3.4.0 <4.0.0`, Flutter constraint `>=3.0.0`, Flutter SDK dependency, `flutter_test`, and `flutter_lints: ^6.0.0`. Declare `lib/data/varieties_clean.json` under `flutter.assets`.

- [x] **Step 2: Write the failing JSON-validity test**

```dart
test('bundled variety data is valid standard JSON', () async {
  final source = await File('lib/data/varieties_clean.json').readAsString();
  final decoded = jsonDecode(source);
  expect(decoded, isA<List<dynamic>>());
});
```

- [x] **Step 3: Run the test and verify the invalid comment block is detected**

Run: `flutter test test/crop_variety_asset_test.dart`

Expected: FAIL with a JSON `FormatException` caused by the `//` record block.

- [x] **Step 4: Remove only the commented record block**

Delete JSON lines containing the commented-out Region 2 `RICE135DAYS` record. Do not alter valid records, IDs, regions, or commas around adjacent records.

- [x] **Step 5: Run the asset test again**

Run: `flutter test test/crop_variety_asset_test.dart`

Expected: PASS.

### Task 2: Add the immutable model, typed errors, and strict JSON data source

**Files:**
- Create: `lib/src/crop_variety.dart`
- Create: `lib/src/crop_variety_data_exception.dart`
- Create: `lib/src/crop_variety_data_source.dart`
- Create: `lib/ph_crop_varieties.dart`
- Create: `test/crop_variety_parsing_test.dart`

**Interfaces:**
- Consumes: `Future<String> Function()` for injected JSON or the package asset key `packages/ph_crop_varieties/lib/data/varieties_clean.json`.
- Produces: `CropVariety`, `CropVarietyDataException`, and `Future<List<CropVariety>> CropVarietyDataSource.load()` for Task 3.

- [x] **Step 1: Write failing model and parsing tests**

Cover a valid record, a nullable growth stage, invalid root JSON, a non-object row, and invalid `varietyID`, `lineCode`, `varietyName`, `growthStage`, and `Region` types. Assert that malformed input throws `CropVarietyDataException` with the record index and field name.

```dart
final record = CropVariety.fromJson({
  'varietyID': 406,
  'lineCode': 'CR',
  'varietyName': 'PSB Cn-01 (USMARC 104)',
  'growthStage': 'days120',
  'Region': 1,
});
expect(record.varietyId, 406);
expect(record.region, 1);
```

- [x] **Step 2: Run the parsing tests and verify they fail**

Run: `flutter test test/crop_variety_parsing_test.dart`

Expected: FAIL because the public model and exception do not exist.

- [x] **Step 3: Implement the immutable model and exception**

Define this public shape and value equality across all five fields:

```dart
final class CropVariety {
  const CropVariety({
    required this.varietyId,
    required this.lineCode,
    required this.varietyName,
    required this.growthStage,
    required this.region,
  });

  final int varietyId;
  final String lineCode;
  final String varietyName;
  final String? growthStage;
  final int region;

  factory CropVariety.fromJson(Map<String, Object?> json);
}
```

`CropVarietyDataException` must implement `Exception`, retain a human-readable `message`, and optionally retain the parser's `cause`.

- [x] **Step 4: Implement the strict injectable data source**

Decode the root as a list, require each item to be a JSON object, validate positive integer IDs, non-empty line codes and names, nullable-or-string growth stages, and integer regions from 1 through 13. Wrap `FormatException` and structural failures as `CropVarietyDataException`.

- [x] **Step 5: Export only the supported public types**

Export `CropVariety`, `CropVarietyDataException`, and the repository added in Task 3 from `lib/ph_crop_varieties.dart`. Keep the data source under `lib/src` and unexported.

- [x] **Step 6: Run the parsing and asset tests**

Run: `flutter test test/crop_variety_asset_test.dart test/crop_variety_parsing_test.dart`

Expected: PASS.

### Task 3: Implement cached filtering and exact selection

**Files:**
- Create: `lib/src/crop_variety_repository.dart`
- Modify: `lib/ph_crop_varieties.dart`
- Create: `test/crop_variety_repository_test.dart`

**Interfaces:**
- Consumes: `CropVarietyDataSource.load()` and the typed model from Task 2.
- Produces: `CropVarietyRepository()`, `CropVarietyRepository.fromJsonLoader(...)`, `getVarieties(...)`, and `findVariety(...)`.

- [x] **Step 1: Write failing fixture-based repository tests**

Test normalization, deterministic sorting, exact duplicate removal, permitted duplicate IDs, unknown filters, missing Region 10, nullable-stage exclusion, cache reuse, and an exact key that maps to conflicting IDs.

```dart
final matches = await repository.getVarieties(
  lineCode: ' cr ',
  region: 1,
  growthStage: 'days120',
);
expect(matches.map((value) => value.varietyName), orderedEquals(<String>[
  'HYBRID',
  'PSB Cn-01 (USMARC 104)',
]));
```

- [x] **Step 2: Write failing production-data regression tests**

Initialize Flutter test bindings and use the default repository. Assert that both Region 1 and Region 13 resolve `CR + days120 + PSB Cn-01 (USMARC 104)` to ID `406`, while the current Region 10 query is empty.

- [x] **Step 3: Run repository tests and verify they fail**

Run: `flutter test test/crop_variety_repository_test.dart`

Expected: FAIL because `CropVarietyRepository` does not exist.

- [x] **Step 4: Implement loading and successful-load caching**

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

Cache one immutable parsed list after a successful load. Share a concurrent in-progress load, clear the in-progress future on failure, and permit a later retry.

- [x] **Step 5: Implement normalization, filtering, and deduplication**

Normalize line codes with `trim().toUpperCase()`, growth stages with `trim().toLowerCase()`, and selection names with `trim().toLowerCase()`. Filter by the three-part key, deduplicate by the five-part key including ID, and sort by case-insensitive display name then ID. Do not reject valid lookups because an unrelated key elsewhere in the source data is ambiguous.

- [x] **Step 6: Implement exact selection**

Call the same three-part filter and match the normalized selected name. Return `null` for no match and the typed record when all matches have one ID. If the requested normalized line/region/stage/name key maps to different IDs, throw `CropVarietyDataException` listing that selection as ambiguous. This local validation is required because the current source contains unrelated `HV` and `days135` conflicts that must not prevent valid RCCR lookups.

- [x] **Step 7: Run all package tests**

Run: `flutter test`

Expected: PASS, including both ID `406` regional regressions.

### Task 4: Add package documentation, example, and publishing metadata

**Files:**
- Create: `README.md`
- Create: `CHANGELOG.md`
- Create: `LICENSE`
- Create: `example/main.dart`
- Modify: `pubspec.yaml`

**Interfaces:**
- Consumes: the public `CropVarietyRepository` API from Task 3.
- Produces: consumer instructions and a runnable selection example; no Farmers App integration.

- [x] **Step 1: Write the README**

Document offline asset behavior, installation, rice/corn line-code mapping, exact region behavior, duplicate-ID policy, the four-part exact selection, Region 10's current empty result, and future Farmers App payload use via `selected.varietyId`.

- [x] **Step 2: Add the ID 406 example**

Create `example/main.dart` with `WidgetsFlutterBinding.ensureInitialized()`, query Region 1 `CR` `days120`, select `PSB Cn-01 (USMARC 104)`, assert ID `406`, and print the selected name and ID. Do not send a network request.

- [x] **Step 3: Add release files**

Add an MIT `LICENSE`, a `CHANGELOG.md` entry for version `0.1.0`, and a package description and topics in `pubspec.yaml`. Do not invent repository, homepage, or issue tracker URLs.

- [x] **Step 4: Format and analyze**

Run: `dart format --set-exit-if-changed .`

Expected: exit code 0.

Run: `flutter analyze`

Expected: exit code 0 with no issues.

### Task 5: Run final package and scope verification

**Files:**
- Verify all files under `D:\projects\flutter-pg-crop-varieties`.
- Verify no changes under either reference repository.

**Interfaces:**
- Consumes: completed Tasks 1 through 4.
- Produces: evidence that the package is testable, publish-ready, scoped correctly, and not published.

- [x] **Step 1: Run the complete test suite**

Run: `flutter test`

Expected: exit code 0 and all tests pass.

- [x] **Step 2: Re-run static gates**

Run: `dart format --set-exit-if-changed .`

Run: `flutter analyze`

Expected: both exit code 0.

- [x] **Step 3: Validate package publication without publishing**

Run: `dart pub publish --dry-run`

Expected: exit code 0. Warnings must be reviewed; fix package-owned actionable warnings without adding fabricated URLs.

- [x] **Step 4: Verify reference repositories remain unchanged**

Run `git status --short --branch` in both `flutter-pg-address-finder-lib` and `pcic_mobile_portal_insurance`.

Expected: only the branch tracking line and no changed paths.

- [x] **Step 5: Report the exact delivered API and verification results**

Report the package path, public library, ID `406` regression results, Region 10 behavior, commands and exit codes, any environment blocker, and that no pub.dev publication or consumer integration occurred.
