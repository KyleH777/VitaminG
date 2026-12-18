---
quick_id: 261218-sol
slug: social-off-for-now
date: 2026-12-18
status: complete
commit: a100231
---

# Quick Task 261218-sol: Social off for now — Summary

`FeatureFlags.socialEnabled` is off. Community tab, people search, usernames, public profiles, applause,
reactions, share-to-community and buddy features are hidden, and every public CloudKit read/write in the
services is refused. New goals are always private. Deleting public data still works. The iOS share sheet on
goal completion stays. No source files were deleted and the SwiftData schema is unchanged.

## Before turning social back on
Goals were public by default in earlier builds. Old goals may still have `isPublic == true`, and
`backfillPublicGoals` would publish them at launch. Reset or re-ask first.

## Also fixed while checking the app
- White screen: the copy on the iOS 26.5 simulator was a June 5 build that crashed at launch in
  `PublicGoalService.syncOwnedPublicGoals` (CKContainer init). That launch path is skipped with social off.
- Goal wizard ignored the picked pre-made goal (stale sheet state), and its save button could stay disabled.
- Home goal rows did nothing when tapped; new goals showed 10% progress.
- Goals challenge card showed hardcoded days and "On track"; it now shows real check-ins.
- Missing "T"/"S" calendar headers; blank Explore icon when selected.

## Checks
- Unit tests: 435 XCTest passes. Remaining failures, all present before this task:
  `test_backfillPublicGoals_skipsGoalsWithExistingRecordID` (needs iCloud),
  `test_addCheckIn_noDuplicateMilestoneAfterGateMarked` (crashes in the full run, passes alone),
  `hasCompletedOnboardingDefaultsToFalseWhenNotSet`.
- Watch app builds. Walked onboarding (after sign-in), Home, Goals, Explore, Profile, Settings in the Simulator.
- Not checked: a real iPhone, Sign in with Apple, iCloud sync, removing real public data.

## Known gaps
- (Join button and dark-panel text fixed in 261218-jct.)
- The bell on Home does nothing; the watch face shows placeholder values.
- Website, privacy page, terms and PrivacyInfo still describe community features.
- Account deletion and Remove My Public Data do not cover community posts, glimpses or presence records.
