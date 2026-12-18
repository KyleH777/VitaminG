---
quick_id: 261115-td1
slug: todays-dose-and-review-cleanup
date: 2026-11-15
status: complete
commit: uncommitted
---

# Summary: Today's Dose ritual + remaining review cleanup

## Delivered — daily ritual
- Services/DoseEngine.swift: DoseDay / BottleSlot / DoseMemory / WeekRecap values; DoseEngine
  (entry-on-day, month bottle, On-this-day lookbacks 1y/6m/1m/7d, 7-day recap, returning-after-gap);
  GratitudePrompts (60 prompts, one per day, no repeat within 60 days); DoseFocusStore (focus goal per
  day in UserDefaults `vg_doseFocusByDay`, max 400 days).
- ViewModels/DoseViewModel.swift: 3-step flow; saves the gratitude line as today's DailyWin through
  DailyWinsViewModel (same validation, sanitising, one-per-day). The line is never sent to the AI service.
- Views/Dose/DoseFlowView.swift (sheet), BottleView.swift (+ WeeklyRecapView), TodaysDoseSection.swift.
- HomeView: AIMotivationSection replaced by TodaysDoseSection, which shows a sealed capsule until
  today's DailyWin exists, then AIMotivationSection + what was written + focus goal + bottle link;
  plus an On-this-day card and, on Sundays, a recap card.
- NotificationScheduler+WeeklyRecap.swift: Sunday 18:00 repeating local notification, scheduled at
  launch when authorized (VitaminGApp).
- No new SwiftData model, no migration, no CloudKit schema change. Account deletion already covers
  everything (DailyWin + UserDefaults domain).
- Tests: DoseEngineTests (12).

## Delivered — review cleanup
- AppLinks.supportEmail = VitaminG.info@gmail.com used in Home contact card (force-unwrap removed),
  profile report mail, About Us, FAQ, Recovery screen.
- Comment and reply buttons no longer passed to CommunityPostCard (sheets left in place, unreachable).
- project.pbxproj: app target SUPPORTED_PLATFORMS = iphoneos iphonesimulator, TARGETED_DEVICE_FAMILY = 1
  (Debug + Release); widget TARGETED_DEVICE_FAMILY = 1.
- PrivacyInfo.xcprivacy: Name, User ID, Photos or Videos, Other User Content (linked, not tracking,
  app functionality).
- PublicProfileData.creatorRecordName (from the profile record's creatorUserRecordID); blocking from a
  profile now also blocks that CloudKit author ID, so their posts are filtered.
- FeedModerationTests marked @MainActor.

## Not verified
- NOT COMPILED, NOT RUN. Build all targets and run the full suite before committing. Likely trouble
  spots: default MainActor isolation in the test target, and the project.pbxproj platform change
  (open the project in Xcode and confirm the app target shows iPhone only).
- Device walk-through: fresh install -> Home shows sealed capsule -> flow saves a win (visible in the
  Wins screen) -> Home shows dose, line, focus; bottle shows one capsule; set device date +7 days ->
  On-this-day card; Sunday -> recap card.

## Still open
- Sign in with Apple token revocation on account deletion (needs Apple key + server step).
- `registerReactionSubscription` has no callers and the app never registers for remote notifications:
  dead code, harmless; remove or finish.
- Widget / Watch do not show dose state yet. Morning notification does not deep-link into the dose.
- The Wins screen and Today's Dose edit the same daily entry; decide whether Wins stays as a tab.
- Worker deploy (season) and the three tip products in App Store Connect.
