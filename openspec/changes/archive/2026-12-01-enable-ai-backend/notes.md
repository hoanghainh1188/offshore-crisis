# Notes — enable-ai-backend

### 2026-12-01 — proposed
- Deploy gate passed: production `/grade-report` and `/npc-reply` answer 200 for an allowed origin and 403 otherwise; Harry set the Anthropic spend limit.
- Found 9 test files that use the real `GameState.ai_config`; a GUT pre-run script keeps them offline (design D2).
- `openspec validate --strict` passes; waiting for an "Approved" PR comment before `/opsx:apply`.

### 2026-12-01 — implemented
- Shipped `ai_config.tres` points at production; `tests/gut_pre_run.gd` keeps GUT offline (guard test `test_offline_suite.gd`); 501 GUT tests pass with no request to `vercel.app` in the log.
- Web build on `localhost:8060` against production: two AI NPC replies (no fallback line) and `[grade] source=ai attempts=1`, then "You handed in your report."
- Seen once, not reproduced: `npc-reply` `502 provider_error` (provider 400 BadRequestError, 292 ms) for Hana; and Hana `honest` + `fact_lit_unconfirmed_note` gave `bad_model_output` from curl. Both fell back correctly; watch in playtests and the prompt tests.

### 2026-12-01 — archived
- Antigravity QA: PASS on `15d2eac` (`playtest/qa-enable-ai-backend.md`); live web NPC reply 200 from production, 501/501 GUT offline.
- Synced the two ADDED requirements into `openspec/specs/npc-ai-reply` and `openspec/specs/report-grading`.
- Follow-ups outside this change: add the itch.io origin in #14 (`itch-release`); watch Hana `honest` `bad_model_output`.
