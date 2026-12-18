---
quick_id: 261218-sol
slug: social-off-for-now
date: 2026-12-18
status: complete
---

# Quick Task 261218-sol: Social off for now

Goal: ship Vitamin G as a private, solo goal app while the core is proven. Sharing happens only when a
goal is finished, through the iOS share sheet. Reversible: one switch, no source files deleted, no
SwiftData schema change.

1. `FeatureFlags.socialEnabled` (off). Gate every public CloudKit read/write in the services, so nothing
   is published even if an entry point is missed. Deletes stay available.
2. Hide entry points: Community tab, people search, profile deep link, public toggles, applause/reactions,
   username step, share-to-community, community challenge option, buddy module.
3. Goals are always saved private while social is off; private becomes the wizard default.
4. Keep solo challenges reachable: Home and Goals challenge cards open the challenge detail screen.
5. Settings: people with already-published data get a "Remove My Public Data" action.
6. Copy: remove community wording from onboarding, FAQ, permission strings.
7. Tests for the switch; stop the SwiftData container-teardown crashes that hide test results.
