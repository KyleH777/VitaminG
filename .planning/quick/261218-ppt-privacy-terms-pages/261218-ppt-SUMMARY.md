---
quick_id: 261218-ppt
slug: privacy-terms-pages
date: 2026-12-18
status: complete
commit: uncommitted
---

# Quick Task 261218-ppt: Privacy and terms pages — Summary

- `docs/privacy.html`, `docs/terms.html`: community features removed; statements checked against the code.
  Added moods, challenge entries (food, spending, progress photos), IP address use by the AI proxy, share sheet.
- Support email replaces the personal one in privacy.html, security.html and SECURITY.md.

- In-app terms PDF regenerated from `docs/terms.html` as `Vitamin_G_Terms_and_Conditions_v3.pdf`; v2 removed.
- `docs/index.html`: community section replaced by "Private by default"; watch, streak, export and device claims
  corrected to match the app. Support and security pages lost their community wording.
- Motto field no longer claims to appear on a public profile while social is off.
- GitHub Pages switched from "workflow" (no workflow existed) to deploy from `main` `/docs`.

Open: the Stats screen says one streak freeze per month, but `StreakFreezeService` allows one per week.
