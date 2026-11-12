---
quick_id: 261111-hn4
slug: remove-fabricated-community-stats
date: 2026-11-11
status: complete
commit: 25503ce
---

# Summary: Remove fabricated community statistics

## Delivered
- CommunityGoalOnboardingScreen: stats row is now "Day 1 Starts" + season duration, followed by
  "One check-in a day, at your own pace." Removed fake joined count, avatar stack, 2% bar.
  Also replaced the "Join thousands already working toward it…" headline (same fabricated claim).
- ChallengeTemplate+Featured: all six templates communitySize = 0; doc comment forbids made-up numbers.
- seedFeaturedTemplates resets communitySize to 0 on featured-type templates (custom/promoted untouched).
- Readers: ChallengeDiscoveryView a11y label, CommunityGoalsLandingView (members line + "Joined" stat),
  CommunityTabView (subtitle + a11y) hide counts at 0. HomeView already did; ChallengeDiscoveryView
  card text already did.
- TrendingGoalItem.hasCommunityStats; static fallback counts zeroed; TrendingNowSection shows
  category emoji + name instead of ring/percent/joined for fallback items.
- Watch: CommunityGlanceView removed from VGWatchContentView (file kept, tags renumbered).
- CommunityStatsHonestyTests (4 tests).

## Not changed — flagged for decision
- WatchFaceView (live tab) is entirely placeholder data: 10:09, 12-day streak, 3/5, "72% Group", "6pm Walk".
- WatchNotificationView "group is at 72%" — preview-only, not shipped in any view tree.
- CommunityGoalsLandingView "We're N% of the way there" is the user's OWN progress worded as collective.
- CommunityTabView fallback card: "Check in with thousands of others…".
- docs/index.html: 72% / "14,267 of 20,000 glimpses" / "4,821 Growing" (handled in website task).
- Support email is inconsistent across SettingsView / HomeView / PublicProfileView.

## Verification
Full suite: 399 tests, 397 passed; 2 failures pre-existing (same as clean HEAD 990f5ab).
Intermittent SwiftData fatal-error crashes in GoalViewModel-family tests also occur on clean HEAD.
VitaminGWatch build: succeeded.
