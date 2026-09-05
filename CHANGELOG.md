# Changelog

## 0.2.0

- Added `getGrowthStages` for discovering valid stages by line code and exact region.
- Kept Region 10 empty when the source contains no Region 10 records.
- Added pub.dev repository metadata and documented the cascading lookup flow.

## 0.1.0

- Added offline crop-variety filtering by line code, region, and growth stage.
- Added exact selected-variety resolution with the source variety ID.
- Added duplicate-ID support, exact-choice deduplication, strict JSON validation, and successful-load caching.
- Added regression coverage for variety ID 406 in Regions 1 and 13 and the current empty Region 10 result.
