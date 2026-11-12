---
quick_id: 261111-u8l
slug: season-aware-ai-motivation
date: 2026-11-11
status: complete
commit: beb1b2a
---

# Summary: Season-aware AI

## Delivered
- AIRequest.season (String?, from Season?) — omitted from JSON when nil.
- Worker SEASON_CONTEXT Map + resolveSeason(); sentence appended to motivation and suggestions prompts.
- Cache keys: vg_motivation_YYYY-MM-DD_<season>, vg_suggestions_YYYY-MM-DD_<season>. Prune logic unchanged:
  removes every key with either prefix except today's current-season pair — old-format keys included
  (covered by test_fetchMotivation_prunesOldAndOtherSeasonKeys).
- test-worker.sh Tests 4–6 (holiday / missing / junk → 200); rate limit renumbered to Test 7.

## Verification
- Local Worker harness (node, mocked bindings + stubbed Anthropic fetch; not committed): 23/23 pass on new
  Worker, 22 fail on old — prompts contain the right sentence, junk/`__proto__`/non-string seasons → evergreen,
  raw junk absent from prompt, bad token still 401.
- test-worker.sh payloads validated as JSON with a stub curl (caught and fixed a quoting bug).
- iOS: AIProxyServiceTests 11/11 pass. Full suite: no new failures (see 261111-hn4 summary).

## Model check (report only)
claude-haiku-4-5-20251001 is still Active (not deprecated/retired). Current Haiku is claude-haiku-5-5.
Not changed — migrating needs care: Haiku 5.5 runs adaptive thinking by default (effort default medium),
which can consume the Worker's 150/200 max_tokens budget.
