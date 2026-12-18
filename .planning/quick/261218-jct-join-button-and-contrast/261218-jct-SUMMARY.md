---
quick_id: 261218-jct
slug: join-button-and-contrast
date: 2026-12-18
status: complete
commit: a100231
---

# Quick Task 261218-jct: Join button and text on dark panels — Summary

- Onboarding "Join the challenge" now joins the season's headline challenge
  (`ChallengeViewModel.joinHeroChallenge`). Repeating onboarding does not add a duplicate.
- Joining, checking in and abandoning a challenge save immediately. They relied on autosave, so a
  force-quit right afterwards lost them.
- New `VGTheme.onDarkMuted`, `onDarkAccent`, `onDarkSage` for text on the brown panels. `muted` measured
  1.6-2.2:1 there. Applied to Home, Profile header, Goals challenge card, welcome, notification and camera screens.

Checks: 440 XCTest passes; the same three failures as 261218-sol. Join, force-quit and relaunch verified
in the Simulator.

Not fixed: the status bar (clock, battery) is still black on the brown screens; `.toolbarColorScheme` has no
effect while the navigation bar is hidden. "Set my own goal first" finishes onboarding on Home without opening the goal form.
