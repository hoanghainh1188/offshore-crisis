# Tasks

## 1. Keep the test suite offline

- [x] 1.1 Write a failing test that `GameState.ai_config` has empty `backend_url` and `grade_url` during the GUT run (D3 guard)
- [x] 1.2 Add `game/tests/gut_pre_run.gd` and register it as `pre_run_script` in `game/.gutconfig.json` (D2); the guard test passes
- [x] 1.3 Run the full GUT suite and check the log has no `[ai] fallback` or `[grade] attempt` lines caused by a real request

## 2. Ship the production URLs

- [x] 2.1 Change `test_ai_config.gd`: expect the two production URLs, `https://`, one host, paths `/npc-reply` and `/grade-report`; confirm it fails
- [x] 2.2 Set `backend_url` and `grade_url` in `game/ai/ai_config.tres`; update the comment in `ai_config.gd`; tests pass

## 3. Docs and check

- [x] 3.1 Update `docs/gdd.md` §13 (URL set after the deploy gate), `backend/README.md` (deploy gate passed 2026-12-01) and add a row to `playtest/tuning-log.md`
- [x] 3.2 Export the web build, serve it on `localhost:8060`, ask one NPC question and submit a report; the console shows an AI reply and `[grade] source=ai attempts=1`
- [x] 3.3 `openspec validate enable-ai-backend --strict`, full GUT suite and web export pass; add a devlog entry in `notes.md`
