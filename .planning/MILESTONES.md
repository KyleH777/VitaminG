# Milestones: Vitamin G

---

## v3.0 Personal Intelligence + Apple Watch — Shipped 2026-06-08

**Phases:** 4 (25–28) | **Plans:** 16 | **Timeline:** 12 days (2026-05-28 → 2026-06-08)
**Code delta:** 44 files, +4,034 / −164 lines (iOS, watchOS, Worker) | **Git commits:** 106

### Delivered

Vitamin G moved to the wrist and got smarter: notifications that adapt to your streak and name your goals, an analytics dashboard with CSV export, an Apple Watch complication with wrist check-in, and Claude-powered goal suggestions and daily motivation through a Cloudflare Worker proxy.

### Key Accomplishments

1. Smart notifications — streak-adaptive tone, two-goal personalization, 7 PM streak-at-risk alert cancelled on any check-in, nudge-time suggestion banner after 14 check-ins
2. Analytics dashboard — Swift Charts weekly/monthly completion trends, LazyHStack all-time heatmap, CSV export via ShareLink
3. Apple Watch app — accessoryRectangular complication (goal + progress ring) and Check In button relayed via WCSession.transferUserInfo
4. Claude integration — `vg-ai-proxy` Cloudflare Worker holds the API key server-side; Explore "Goals for you" card and Home daily motivation, cached per day with VGQuoteBank fallback

### Stats

- Requirements: 12/12 delivered (reconciled at archive time)
- Deferred to future: WATCH-01, WATCH-04, ANLT-01

### Known Deferred Items

Known deferred items at close: 13 (see STATE.md Deferred Items — covers v2.0 and v3.0)

- Phase 27 human verification + 1 pending HUMAN-UAT scenario; Phase 28 UAT partial
- App defaults to light mode until a dark-theme pass ships

### Archives

- `.planning/milestones/v3.0-ROADMAP.md`
- `.planning/milestones/v3.0-REQUIREMENTS.md`

---

## v2.0 Social Growth Engine — Shipped 2026-05-28

**Phases:** 9 (16–24) | **Plans:** 40 | **Timeline:** 13 days (2026-05-16 → 2026-05-28)
**Code delta:** 138 files, +12,341 / −536 lines | **Git commits:** 265

### Delivered

A social growth layer on top of v1.0: 5-tab navigation, Apple-only onboarding with usernames and moderation, a new Home dashboard and goal wizard, tip jar + About + Settings, the Explore tab, a live Community hub, public profiles with follow/cheer/Discover, streak freeze and milestone celebrations, and refreshed widgets.

### Key Accomplishments

1. Navigation + onboarding overhaul — stable `Tab` enum, Apple Sign-In only, T&C, unique usernames, profile photos, permission priming, Report/Block (Guideline 1.2)
2. Home + goals flow — streak/quote dashboard, 3-path goal creation wizard, goal detail day grid with check-in celebration
3. Monetization + settings — StoreKit 2 tip jar, About page with founder bio, Settings (appearance, privacy, nudge time, support)
4. Explore + Community — daily goal gifter (shake/tap), mood check-in, Vitamin Shelf, Trending Now, stuck-day gifts; Glimpses carousel, Active Today, Glowing spotlight, feed with replies/photos, applause
5. Social graph — redesigned public profiles, follow + daily cheer, Discover goal/people search (SchemaV9)
6. Milestones + widgets — ISO8601 weekly streak freeze, milestone/completion celebrations, achievement posts (SchemaV10), v2.0 widgets with active goal progress

### Stats

- Requirements: 66/66 delivered (reconciled at archive time)
- Schema versions: SchemaV8 → SchemaV10

### Known Deferred Items

- Human/device verification outstanding for Phases 18, 19, 22, 23, 24; Phase 23 HUMAN-UAT has 6 pending scenarios
- Phase 17 onboarding UAT left partial after a launch blocker (since resolved) — re-run on device
- TrendingGoal CKRecord schema not deployed — Trending Now uses static fallback data

### Archives

- `.planning/milestones/v2.0-ROADMAP.md`
- `.planning/milestones/v2.0-REQUIREMENTS.md`

---

## v1.0 MVP — Shipped 2026-05-15

**Phases:** 15 | **Plans:** 67 | **Timeline:** 42 days (2026-04-03 → 2026-05-15)
**LOC:** ~16,917 Swift | **Git commits:** 436

### Delivered

A full-featured iOS app for tiered goal tracking and daily gratitude. Ships with CloudKit sync, home/lock screen widgets, challenge platform with community features, gratitude module, goal progress visualization, user profiles with deep links, and App Store-quality onboarding.

### Key Accomplishments

1. Shipped full 4-tier goal management with SwiftData + CloudKit transparent sync
2. Challenge Platform — configurable template engine with 3 featured challenges, custom builder, 5 optional modules
3. Community features — CloudKit public DB posts, reactions, profanity filtering
4. User Profiles — AvatarView, privacy toggle, profile sharing with vitaming:// deep links
5. Daily Wins / Gratitude module + Goal Progress rings with momentum scoring and milestone celebrations
6. Full accessibility + polish — Dark Mode, Dynamic Type, VoiceOver, App Store-quality onboarding

### Stats

- Requirements: 98/98 satisfied (100%)
- Phases: 15 complete (original plan: 6; expanded through 9 addition phases)
- Plans: 67 complete, all with summaries
- Schema versions: 8 (SchemaV1 → SchemaV8 via VersionedSchema migrations)

### Known Deferred Items

- Full Nyquist test compliance (0/15 phases nyquist_compliant=true in VALIDATION.md)
- Physical device cross-device iCloud sync test (SYNC-01 requires two devices on same iCloud account)
- Physical device widget rendering confirmation (WIDGET-01, WIDGET-02, WIDGET-05)
- AppRouter.navigate()/pop() dead API surface (no call sites outside deep link path)

### Archives

- `.planning/milestones/v1.0-ROADMAP.md`
- `.planning/milestones/v1.0-REQUIREMENTS.md`
- `.planning/milestones/v1.0-MILESTONE-AUDIT.md`

---
