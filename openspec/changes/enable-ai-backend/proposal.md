# Proposal

## Why

The game can already ask the AI backend for NPC replies (`game-ai-client`) and for a report
grade (`game-report-grading`), but `game/ai/ai_config.tres` ships with both URLs empty, so
every run uses the pre-written lines and keyword grading. The deploy gate is now passed
(2026-12-01): the production backend answers both endpoints, the Vercel rate limit is set,
and Harry set a monthly spend limit in the Anthropic console. This change turns the AI on in
the shipped game (issue #48).

## What Changes

- Set the shipped AI data file (`game/ai/ai_config.tres`):
  - `backend_url` = `https://offshore-crisis-backend.vercel.app/npc-reply`
  - `grade_url` = `https://offshore-crisis-backend.vercel.app/grade-report`
  - Timeouts and the NPC call budget stay as they are.
- Keep the GUT suite offline: a GUT pre-run script points `GameState` at an AI config with
  empty URLs, so no test (locally or in CI) sends a request to the production backend.
  Tests that need a backend keep setting their own fake URL, as they do today.
- Replace the two "shipped config is empty" tests with tests that check the shipped URLs:
  `https://`, the same host, and the right endpoint paths.
- Docs: GDD §13 no longer says the URL stays empty; `backend/README.md` deploy gate marked as
  passed; `ai_config.gd` comment updated; one row in `playtest/tuning-log.md`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `npc-ai-reply`: adds a requirement for the shipped `backend_url`.
- `report-grading`: adds a requirement for the shipped `grade_url`.

## Impact

- `game/ai/ai_config.tres`, `game/ai/ai_config.gd` (comment only).
- `game/.gutconfig.json` and a new `game/tests/gut_pre_run.gd`.
- `game/tests/unit/test_ai_config.gd`.
- `docs/gdd.md` §13, `backend/README.md`, `playtest/tuning-log.md`.
- No backend code, no prompt and no project-setting changes.
- Cost: every web run can now make up to 40 NPC calls and 2 grade calls; the spend limit and
  the shared 30 requests/minute/IP rate limit cap it.
- Until the itch.io origin is added to `ALLOWED_ORIGINS` (#14, `itch-release`), a build on
  itch gets `403` and falls back; native builds (no `Origin` header) always fall back.
