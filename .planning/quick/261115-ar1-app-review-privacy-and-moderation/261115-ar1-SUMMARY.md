---
quick_id: 261115-ar1
slug: app-review-privacy-and-moderation
date: 2026-11-15
status: complete
commit: uncommitted
---

# Summary: App Review privacy + moderation fixes

## Delivered
- AIConsent (Services): undecided / granted / declined in UserDefaults `vg_aiConsent`; shared disclosure copy.
- AIViewModel: `hasConsent` closure (default AIConsent.isGranted) checked before both fetches. Without
  consent: quote-bank copy + static suggestions, service never called. Revoking resets live copy.
- AIConsentSheet (Views/Sheets): names Anthropic, lists what is sent, Allow / Not Now, privacy link.
- AIMotivationSection: "Personalize with AI" button while undecided. GoalSuggestionsCard: honest
  title/subtitle when not personalized + the same button. Home/Explore `.task(id: aiConsentRaw)`
  so the fetch re-runs when the choice changes.
- SettingsView: "Personalize with AI" toggle + disclosure footnote in Privacy; new Legal section with
  Privacy Policy and Terms links (AppLinks).
- FeedModeration + HiddenContentStore (Services/FeedModeration.swift): reported post IDs persisted
  locally (max 500) and filtered on every feed load; authors blocked by CloudKit
  `creatorUserRecordID` (no schema change). Both view models hide on report even if the network
  call fails, and gained `blockAuthor(of:)`.
- CommunityPostCard: optional `onBlock`; dialog offers "Block This Author"; copy no longer promises
  a 3-report threshold. Wired in CommunityFeedView and GlobalFeedSection.
- PublicProfileView: alert now offers Report (calls the previously unreachable `reportUser`) + Block.
- VitaminG.entitlements: removed `com.apple.developer.aps-environment` (kept `aps-environment`).
- docs/privacy.html: AI section + third-party table now say goal titles, tier, streak, season are
  sent only after opt-in; date bumped. docs/terms.html: site URL -> kyleh777.github.io/VitaminG.
- Tests added: AIConsentGateTests (4), FeedModerationTests (3).

## Not verified
- NOT COMPILED, NOT RUN. Written without Xcode. Build all targets and run the full suite first.
- Device check: fresh install -> Home shows quote + "Personalize with AI"; Allow -> Claude dose loads;
  Settings toggle off -> quote returns; Explore card mirrors this. Report a post -> gone, stays gone
  after relaunch. Block This Author -> all their posts gone. Profile -> Report opens mail.

## Findings left open (need the user's call)
- Comments (CommentSheetView) are stored only in UserDefaults on the author's device; replies are
  written to CloudKit but never fetched or displayed. Neither is visible to other users, so no report
  action was added — but both are dead-end features.
- Blocking from a public profile stores the profile record ID, which does not match a post's CloudKit
  creator ID, so it does not filter that person's posts. Block from a post does.
- Three different contact addresses in the app: VitaminG.info@gmail.com (Settings, site),
  hello@vitamingapp.com (Home, FAQ, About Us), support@vitamingapp.com (report user, recovery).
  Report emails go to support@vitamingapp.com — confirm that inbox exists.
- PrivacyInfo.xcprivacy still declares no collected data types.
- Sign in with Apple token is not revoked on account deletion.
