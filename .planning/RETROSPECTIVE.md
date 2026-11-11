# Retrospective: Vitamin G

---

## Milestone: v1.0 — MVP

**Shipped:** 2026-05-15
**Phases:** 15 | **Plans:** 67 | **Timeline:** 42 days

### What Was Built

1. Full 4-tier goal management with CloudKit transparent sync and home/lock screen widgets
2. Configurable Challenge Platform — template engine, 3 featured challenges, custom builder, 5 modules
3. Community feed with CloudKit public DB, reactions, profanity filtering
4. User Profiles with AvatarView, privacy toggle, deep links (vitaming:// scheme)
5. Daily Wins / Gratitude module with dedicated tab and "What's your win today?" notification
6. Goal Progress rings, 30-day chart, momentum scoring, micro-milestone celebrations
7. App Store-quality onboarding, Dark Mode, Dynamic Type, VoiceOver

### What Worked

- **VersionedSchema from day one** — paying the upfront cost of SchemaV1 enabled 8 schema migrations (V1→V8) across the milestone without data loss. Would have been painful to retrofit.
- **Template-driven Challenge Platform** — ChallengeTemplate config driving all challenge behavior (CHAL-07) meant adding all 5 optional modules without core engine changes. Design decision paid off.
- **TDD for engine-layer code** — StreakEngine, ProgressViewModel, ChallengeStreakEngine all developed test-first. Caught DST edge cases and index-out-of-bounds bugs before they reached UI.
- **Verification Sprint (Phase 8)** — Dedicated phase to write missing VERIFICATION.md files for phases 2, 3, 7 was the right call. Audit revealed real gaps; Phase 8 closed them cleanly.
- **Decimal phase numbering** — Phases 8, 9, 10 inserted as integers but treated as ordered insertions. Worked cleanly; ROADMAP stayed legible.
- **CloudKit public DB for community** — No server backend required for community posts, reactions, public profiles. Kept the app dependency-free.

### What Was Inefficient

- **Audit ran before Phase 8–15 existed** — The v1.0 milestone audit (April 16) was run before 9 remediation and feature phases completed. Audit status was `gaps_found` at close but most gaps were already resolved. A re-run audit would have been cleaner.
- **REQUIREMENTS.md checkbox staleness** — Checkboxes for Phase 4/5 requirements went stale for months (marked Pending when phases were complete). Should have updated checkboxes at each phase transition, not just at milestone close.
- **Nyquist compliance at 0/15** — No phases achieved nyquist_compliant: true in VALIDATION.md. Test coverage was adequate for engine-layer code but UI flows lacked automated coverage. Something to address in v2.
- **Phase ordering drift** — ROADMAP listed phases 11, 12 after 13, 14 in the bullet list due to execution order drift. The Progress table was accurate but visual ordering was confusing.

### Patterns Established

- `ModelContainerFactory.makeContainer(inMemory: true)` — standard test harness for SwiftData unit tests. Use this in every phase.
- `@MainActor XCTestCase` class — required pattern for all SwiftData tests.
- `VersionedSchema` migration plan (`VitaminGMigrationPlan`) — stage migrations in `willMigrate`/`didMigrate` closures; test with in-memory containers.
- Pure struct ViewModels (StreakEngine, ProgressViewModel) — engine-layer logic decoupled from SwiftUI/SwiftData for easy unit testing.
- Override injection on Observable ViewModels — pass services in init for testability; production code uses singleton.
- `targetEnvironment(simulator)` guards — skip App Group + CloudKit in simulator to prevent test runner crashes.

### Key Lessons

1. **Verify early** — Running the audit before major feature phases completed created confusion. Run `gsd:audit-milestone` after all planned work is done.
2. **Tick checkboxes at phase transition** — Don't let REQUIREMENTS.md drift; update status when the phase SUMMARY is written.
3. **Physical device testing can't be fully automated** — SYNC-01 (cross-device iCloud) and widget rendering require hardware. Budget time for this in planning.
4. **Template-driven features scale better than type-branched features** — ChallengeTemplate proved this. Apply the same pattern to notification types and widget variants in v2.
5. **Schema version discipline pays dividends** — Every schema change via VersionedSchema, no exceptions. This constraint saved data loss risks multiple times.

### Cost Observations

- Model mix: primarily claude-sonnet-4-6
- Sessions: ~20+ sessions across 42 days
- Notable: Large phases (13, 14) with wave-based parallelization reduced per-task context overhead

---

## Milestone: v2.0 — Social Growth Engine

**Shipped:** 2026-05-28
**Phases:** 9 (16–24) | **Plans:** 40

### What Was Built
- 5-tab navigation with a stable `Tab` enum; Stats and Daily Wins moved under Home
- Apple-only onboarding: T&C, unique usernames, profile photos, permission priming, Report/Block
- New Home dashboard, 3-path goal wizard, goal detail day grid + check-in celebration
- StoreKit 2 tip jar, About page with founder bio, Settings with appearance/privacy/nudge time
- Explore tab (gifter, mood, Vitamin Shelf, Trending, stuck-day gifts) and a live Community hub with applause
- Public profiles, follow/cheer, Discover search; streak freeze + milestone celebrations; v2.0 widgets

### What Worked
- Wave 0 RED test scaffolding before implementation kept ViewModel logic honest (Phases 18, 19, 21, 22)
- Doing widgets last — read-only consumers built once SchemaV10 was stable, with a grep audit of all 14 mutation sites
- Lightweight SchemaV9/V10 migrations with no data-loss incidents

### What Was Inefficient
- Requirement checkboxes and traceability were never updated during execution; reconciled only at archive time
- v2.0 was never formally closed before v3.0 started — REQUIREMENTS.md was overwritten and had to be recovered from git
- Phase 17 UAT stopped at a launch blocker and was never re-run
- Several phases finished `human_needed`, and device verification piled up

### Patterns Established
- Daily gates via UserDefaults date keys plus day-of-year deterministic selection (gifter, stuck-day gifts, quotes)
- CloudKit public-DB features fall back silently to static data
- Fire-and-forget CloudKit Tasks from check-in/launch hooks

### Key Lessons
- Close each milestone before starting the next — the archive step is what keeps requirements traceable
- Treat CloudKit Console schema deploys (TrendingGoal, indexes) as tracked tasks, not notes

### Cost Observations
- Sessions/model mix not recorded
- Notable: 265 commits in 13 days

---

## Milestone: v3.0 — Personal Intelligence + Apple Watch

**Shipped:** 2026-06-08
**Phases:** 4 (25–28) | **Plans:** 16

### What Was Built
- Streak-adaptive, goal-aware notifications; 7 PM streak-at-risk alert; nudge-time suggestion banner
- Analytics dashboard: Swift Charts trends, all-time heatmap, CSV export
- Apple Watch app with accessoryRectangular complication and wrist check-in
- Claude goal suggestions + daily motivation through the `vg-ai-proxy` Cloudflare Worker

### What Worked
- The proxy-first AI design: key kept server-side, per-day caching, and graceful VGQuoteBank fallback
- Routing Watch check-ins through the same `addCheckIn` path as iOS/widgets avoided divergent streak logic
- The verifier caught the NOTIF-03 14-check-in guard gap

### What Was Inefficient
- The Phase 25 gap was fixed but its VERIFICATION.md was never re-run, so the audit still flagged it
- Watch provisioning (App Groups, entitlements) required manual Developer Portal steps mid-phase

### Patterns Established
- Protocol seams around network services (AIProxyService) for testable ViewModels
- App Group FIFO histories for lightweight on-device analytics (check-in hours)

### Key Lessons
- Re-run verification after closing a gap so the status reflects reality
- Plan physical-device UAT time into Watch/widget phases up front

### Cost Observations
- Sessions/model mix not recorded
- Notable: 106 commits in 12 days

---

## Cross-Milestone Trends

| Metric | v1.0 | v2.0 | v3.0 |
|--------|------|------|------|
| Phases | 15 | 9 | 4 |
| Plans | 67 | 40 | 16 |
| Days | 42 | 13 | 12 |
| LOC (Swift) | ~16,917 | +12.3K delta | ~33.5K total at close |
| Requirements | 98/98 | 66/66 | 12/12 |
| Nyquist compliant | 0/15 | 6/9 | 2/4 |
| Schema versions | 8 | 10 | 10 |
