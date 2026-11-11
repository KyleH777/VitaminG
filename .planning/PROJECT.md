# Vitamin G

## What This Is

Vitamin G is an iOS + watchOS app for daily gratitude and tiered goal tracking. Users set goals across four tiers — from immediate wins to life goals — get a streak-aware, goal-aware morning notification, track streaks and progress, and check in from the app, widgets, or their Apple Watch. A social layer (public profiles, follows, cheers, a live community hub with applause) and Claude-powered goal suggestions and daily motivation keep them going. It's "Vitamin G for Gratitude": a daily dose of intentionality.

## Core Value

Every morning, the user is reminded of their goals — making progress feel inevitable, not accidental.

## Current State

**Shipped:** v1.0 MVP (2026-05-15) · v2.0 Social Growth Engine (2026-05-28) · v3.0 Personal Intelligence + Apple Watch (2026-06-08)

- ~33.5K lines of Swift across iOS app, widgets, watchOS app + complication; Cloudflare Worker (`worker/`) for the AI proxy
- SwiftData SchemaV1 → SchemaV10; CloudKit private DB (sync) + public DB (community, profiles, public goals)
- 5 tabs: Home · Goals · Explore · Community · Profile
- Outstanding: device verification for several v2.0/v3.0 phases (see STATE.md Deferred Items); light mode forced until a dark-theme pass

## Next Milestone Goals

Not yet defined — run `/gsd:new-milestone`. Candidates carried forward:
- Close out device/UAT verification debt before an App Store release
- Dark-theme pass (re-enable System/Dark appearance)
- Deferred features: Watch streak complication (WATCH-01), per-goal streak history chart (ANLT-01), follow-filtered community feed
- Deploy TrendingGoal CloudKit schema so Trending Now shows live data

## Requirements

### Validated

- ✓ Four-tier goal system with CRUD, completion toggle, sorting — v1.0 (Phase 2)
- ✓ VersionedSchema SwiftData models + ModelContainerFactory — v1.0 (Phase 1)
- ✓ App Group + CloudKit-ready ModelContainer shared with widget targets — v1.0 (Phase 1)
- ✓ MVVM architecture with @Observable ViewModels — v1.0 (Phase 1)
- ✓ Secure input validation (100/500/300 char limits, sanitization) — v1.0 (Phase 1)
- ✓ CompletionEvent-based streak computation (per-tier + global) — v1.0 (Phase 3)
- ✓ Stats screen with heatmap, streak cards, completion rate — v1.0 (Phase 3)
- ✓ Personalized daily push notifications (top 3 active goal titles, user time) — v1.0 (Phase 3)
- ✓ CloudKit transparent sync across devices — v1.0 (Phase 4)
- ✓ systemMedium home screen widget + accessoryRectangular lock screen widget — v1.0 (Phase 4)
- ✓ First-launch onboarding with tier explanation and first-goal creation — v1.0 (Phase 5)
- ✓ App Store-quality polish: Dark Mode, Dynamic Type, VoiceOver — v1.0 (Phases 5, 9)
- ✓ CloudKit schema promoted to Production, PrivacyInfo.xcprivacy, TestFlight — v1.0 (Phase 6)
- ✓ User Profiles with AvatarView, privacy toggle, public goals, profile sharing — v1.0 (Phase 7)
- ✓ vitaming:// deep link receive handler for incoming profile links — v1.0 (Phase 10)
- ✓ DailyWin model + DailyWinsView + "What's your win today?" notification variant — v1.0 (Phase 11)
- ✓ Progress rings on goal cards + per-goal history + micro-milestone celebrations + momentum score — v1.0 (Phase 12)
- ✓ ChallengeTemplate engine (SchemaV4) with 3 featured challenges + custom builder — v1.0 (Phase 13)
- ✓ Community feed with CloudKit public DB, reactions, profanity filter, 5 optional modules — v1.0 (Phase 14)
- ✓ ChallengeDiscoveryView redesign, Community Goals landing, ProfileView fixes, username (SchemaV8) — v1.0 (Phase 15)
- ✓ 5-tab navigation with stable Tab enum; Stats/Wins as Home destinations — v2.0 (Phase 16)
- ✓ Apple-only onboarding: T&C, unique username, profile photo, permission priming, Welcome Back, Report/Block — v2.0 (Phase 17)
- ✓ Home dashboard, 3-path goal wizard, goal detail day grid + check-in celebration — v2.0 (Phase 18)
- ✓ StoreKit 2 tip jar, About page with founder bio, Settings, nudge-time picker — v2.0 (Phase 19)
- ✓ Explore tab: gifter, mood check-in, Vitamin Shelf, Trending Now, stuck-day gifts — v2.0 (Phase 20)
- ✓ Community hub: Glimpses, Active Today, Glowing, feed with replies/photos, applause — v2.0 (Phase 21)
- ✓ Public profiles, follow/cheer, Discover goal + people search — v2.0 (Phase 22)
- ✓ Streak freeze, milestone/completion celebrations, achievement posts — v2.0 (Phase 23)
- ✓ Widgets show streak + active goal progress; reloads wired to all mutations — v2.0 (Phase 24)
- ✓ Streak-adaptive, goal-aware notifications + 7 PM streak-at-risk alert + nudge-time suggestion — v3.0 (Phase 25)
- ✓ Analytics: completion trends chart, all-time heatmap, CSV export — v3.0 (Phase 26)
- ✓ Apple Watch complication + wrist check-in via WatchConnectivity — v3.0 (Phase 27)
- ✓ Claude goal suggestions + daily motivation via Cloudflare Worker proxy — v3.0 (Phase 28)

### Active

(None — define with `/gsd:new-milestone`)


### Out of Scope

| Feature | Reason |
|---------|--------|
| Android / cross-platform | iOS-native only — SwiftData/CloudKit ecosystem |
| Web dashboard | Native iOS is the experience |
| Goal collaboration / team goals | Social layer is follow/cheer/applause only; shared goals would need real-time sync + moderation |
| Vision board / image collage | Complex media pipeline, CloudKit size limits |
| Recurring / habit goals | Different product primitive from aspirational goal tracking |
| Markdown / rich text in goals | Increases validation complexity; plain text is safer |
| In-app calendar integration | Morning push notification covers the reminder use case |
| Embedded Anthropic API key | ToS + security risk — the Cloudflare Worker proxy is mandatory |
| Watch-native SwiftData store | WatchConnectivity is the only reliable iPhone↔Watch bridge |
| APNs push server | Local notifications cover every use case so far |
| External tip/payment links, IAP SDKs | Guideline 3.1.1; StoreKit 2 covers it natively |
| Live presence heartbeat | CloudKit write quota + battery; "Active Today" instead |

## Context

- Target platform: iOS 17+ (SwiftData, @Observable, modern SwiftUI APIs)
- Architecture: MVVM with SwiftData + WidgetKit + CloudKit (private + public DB)
- Distribution: App Store + portfolio showcase
- Schema versioned from day one (SchemaV1 → SchemaV10 via VitaminGMigrationPlan)
- Challenge Platform is template-driven — adding new challenge types requires zero core logic
- Community features use CloudKit public DB — no server backend required
- 5-tab navigation (v2.0): Home · Goals · Explore · Community · Profile
- watchOS app + complication (v3.0) fed by WatchConnectivity snapshots
- AI features call a Cloudflare Worker (`vg-ai-proxy`), not the Anthropic API directly; all AI UI degrades to local copy

## Constraints

- **Tech Stack**: Swift, SwiftUI, SwiftData — no third-party dependencies unless necessary
- **Security**: All String inputs must have strict character limits and validation; local SwiftData storage must be treated as untrusted input boundary
- **Platform**: iOS 17+ / watchOS 10+ minimum for SwiftData and modern SwiftUI APIs
- **Distribution**: Must meet App Store Review Guidelines — proper notification permissions, no background abuse
- **Architecture**: MVVM strictly enforced — no business logic in Views

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| SwiftData over CoreData | Modern Swift-native API, SwiftUI integration, CloudKit sync built-in | ✓ Good — paid upfront with VersionedSchema, paid off across 8 schema versions |
| MVVM architecture | Clean separation, testable ViewModels, industry standard for iOS | ✓ Good — ChallengeViewModel, DailyWinsViewModel etc. all clean |
| SwiftUI-first UI | Matches SwiftData, enables widgets via WidgetKit naturally | ✓ Good |
| 4-tier goal hierarchy | Maps to realistic planning horizons | ✓ Good — core differentiator |
| Input validation at model layer | Defense in depth even for local storage | ✓ Good |
| VersionedSchema from Phase 1 | One-time cost to enable safe future migrations | ✓ Good — enabled 8 schema versions without data loss |
| Template-driven Challenge Platform | ChallengeTemplate config drives all challenge types; zero core logic per type | ✓ Good — CHAL-07 validated |
| CloudKit public DB for community | Posts, reactions, public profiles — no server required | ✓ Good — no backend cost |
| On-device profanity filter | No server round-trip for content moderation | ✓ Good — fast rejection UX |
| Decimal phase numbering for insertions | Clean insertion semantics without renumbering existing phases | ✓ Good |
| App Group UserDefaults for widget sync | Widgets read from shared store; no file I/O complexity | ✓ Good |
| Tab enum with stable String raw values (v2.0) | Deep links + widget intents survive tab reordering | ✓ Good |
| Apple Sign-In only (v2.0) | iOS-native identity; fewer dependencies | ✓ Good |
| Username uniqueness via post-save race check, no `.unique` (v2.0) | CloudKit can't enforce atomic uniqueness | ✓ Good |
| StoreKit 2 consumables only (v2.0) | Guideline 3.1.1; no SDK | ✓ Good |
| "Active Today" instead of live heartbeat (v2.0) | CloudKit quota + battery | ✓ Good |
| ISO8601 calendar for weekly streak freeze (v2.0) | Monday reset correctness across year boundaries | ✓ Good |
| Widgets phase last (v2.0) | Read-only consumers need a stable schema | ✓ Good |
| Cloudflare Worker proxy for Claude (v3.0) | API key never ships in the binary; prompts built server-side | ✓ Good |
| Per-day AI cache + VGQuoteBank fallback (v3.0) | One call/day max; works offline | ✓ Good |
| WatchConnectivity-only Watch data path (v3.0) | Watch CloudKit sync unreliable | ✓ Good |
| Force light mode until dark pass (post-v3.0) | v2/v3 screens not fully dark-mode tuned | ⚠️ Revisit |
| GSD requirement checkboxes during execution | Fell out of date in v2.0/v3.0; reconciled at archive | ⚠️ Revisit — update traceability per plan |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd:complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-11-11 after v2.0 + v3.0 milestones archived*
