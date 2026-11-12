# Real-device manual test checklist — holiday release

Use a physical iPhone (+ paired Apple Watch). Date must be between Nov 1 and Jan 1.

## 1. Fresh install — onboarding
- [ ] Delete app, install build, launch. App opens (no store error screen).
- [ ] Community challenge screen: ❄️ "COMMUNITY CHALLENGE", "Holiday Strong Challenge", "Daily movement · Gratitude check-ins · Accountability".
- [ ] Stats row shows only "Day 1 / Starts" and "30 / Days". No "Joined" count, no avatars, no progress bar.
- [ ] Headline subcopy reads "Pick something that matters and check in once a day." (no "thousands").
- [ ] VoiceOver on the card reads "Holiday Strong Challenge. 30 days." — no participant number.
- [ ] Notification screen preview reads "Day 12 of Holiday Strong. You're 40% there."
- [ ] Challenges tab → Trending shows exactly: Holiday Strong, 30 Days of Gratitude, Clear-Headed Holidays, Save $5,000. No "joined"/"members" text on any card.
- [ ] Join Holiday Strong → check in (multi-step) → second check-in same day is refused.
- [ ] Explore → Trending Now (if CloudKit TrendingGoal has no records): cards show category emoji + name, no ring, no "% community", no "joined".

## 2. Existing install with an active summer challenge (upgrade test)
Setup: install the CURRENT App Store build, join "90-Day Summer Body" (and optionally "Dry Summer"), check in at least once, then install this build over it.
- [ ] App opens with all goals and the summer challenge intact.
- [ ] Challenges → Trending now shows the 4 holiday templates; Summer Body / Dry Summer no longer listed; Save $5,000 appears once (not duplicated).
- [ ] Open the active Summer Body challenge (Home / Community tab): title, day count, streak, milestones unchanged.
- [ ] Check in to Summer Body today → succeeds; Check-in again → "already checked in".
- [ ] Community tab card shows "N days left" with no "members" count; landing screen shows Day / Days Left only (no "Joined", no "N members").
- [ ] Home community card shows no "people participating" line.
- [ ] Re-open Challenges several times → no duplicate templates appear.
- [ ] If you have a second device on the same iCloud account: open Challenges on both, wait for sync, check for duplicate holiday templates (known risk).

## 3. Widget
- [ ] Add home-screen (small + medium) and lock-screen widgets; they show the current top goal/streak.
- [ ] Check in a goal in the app → widgets update within a few seconds.
- [ ] Interactive widget check-in (if present) → app reflects the check-in on next open.

## 4. Apple Watch
- [ ] Watch app pages: Today, Goal list, Watch face — the Community glance ("Summer body", 72%) is gone.
- [ ] Check in from the watch → iPhone app shows the check-in; watch shows checked-in state.
- [ ] Check in on the iPhone → watch Today glance updates.
- [ ] Note: the Watch face page still shows placeholder values (10:09, 12-day streak, 72% Group) — known, not in this release's scope.

## 5. AI dose card (deploy the Worker first)
- [ ] Home → daily dose shows a Claude message (not the quote-bank fallback) on first open of the day.
- [ ] Message is seasonally aware but names no specific holiday and doesn't assume cold weather.
- [ ] Force-quit + reopen same day → same message (cache hit, no new request).
- [ ] Goal suggestions appear (3 items) and look reasonable.
- [ ] Airplane mode on a new day (or after deleting/reinstalling) → fallback quote + static suggestions, no error UI.
- [ ] Message contains no markdown artifacts (#, **).

## 6. Store-load resilience (smoke)
- [ ] Normal launch never shows "We couldn't open your data". (The failure path itself is covered by unit tests; it can't be triggered safely on a real device.)
