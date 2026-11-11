---
quick_id: 261111-b5b
slug: seasonal-content-holiday
date: 2026-11-11
status: complete
commit: bb3be3c
---

# Quick Task 261111-b5b Summary: Date-driven seasonal content

## Delivered
- `Models/SeasonalContent.swift` — `Season` enum + `current(for:calendar:)`; per-season featured
  titles, hero emoji/title/subtitle/duration/a11y label, notification preview, watch glance title.
  Foundation-only; shared with the VitaminGWatch target via absolute PBXFileReference
  (same pattern as WatchSnapshot.swift).
- `ChallengeTemplate+Featured.swift` — Holiday Strong, 30 Days of Gratitude (`mindfulness`),
  Clear-Headed Holidays; `allFeaturedTemplates`; `Season.featuredTemplates`. Summer templates and
  Save $5,000 unchanged. No schema change.
- `ChallengeViewModel.seedFeaturedTemplates(context:date:calendar:)` — per-title idempotent sync scoped
  to `challengeType == "featured"`; toggles `isFeatured`, inserts missing, never deletes.
- Onboarding (community + notification preview) and watch glance read from `Season`.
- `SeasonalContentTests` — 22 tests (boundaries, catalog, fresh install, summer→holiday,
  active summer challenge, idempotency, custom-title isolation).

## Deviations
- New code carries no fabricated participant count (hero a11y label omits "4,821"; new templates
  use communitySize 0) — anticipates quick task for fabricated-stats removal.
- pbxproj: first attempt reused existing ID AA2703000000000005 (collision with WatchReceiver);
  caught by the watch build, fixed with fresh IDs AA2711000000000001/2.

## Verification
- `xcodebuild test -scheme VitaminG` (iPhone 17 sim): 378 tests, 376 passed, 2 failed.
  Both failures are pre-existing — reproduced on clean HEAD 990f5ab in a separate worktree:
  - Phase22PublicGoalServiceTests.test_backfillPublicGoals_skipsGoalsWithExistingRecordID
  - PublicProfileViewModelTests.test_fetchProfile_networkFailure_transitionsToError
- `xcodebuild build -scheme VitaminGWatch`: BUILD SUCCEEDED.

## Known risk (unchanged)
Per-device seeding into a CloudKit-synced store can duplicate a featured template across devices
before sync converges.
