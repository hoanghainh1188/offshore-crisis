# QA Report: `enable-ai-backend` (PR #49)

- **PR:** https://github.com/hoanghainh1188/offshore-crisis/pull/49
- **Branch:** `change/enable-ai-backend`
- **Commit:** `15d2eacaed0845a67535a752e69fed3b65c68052` (`15d2eac`)
- **Specs:**
  - `openspec/changes/enable-ai-backend/specs/npc-ai-reply/spec.md`
  - `openspec/changes/enable-ai-backend/specs/report-grading/spec.md`
- **Owner:** Claude Code
- **QA:** Antigravity
- **Date:** 2026-12-01

## Commands & Results

| Command | Dir | Result | Notes |
|---|---|---|---|
| `openspec validate enable-ai-backend --strict` | repo root | PASS | `Change 'enable-ai-backend' is valid` |
| `godot --headless --path game --import` | repo root | PASS | Exited with code 0 |
| `godot --headless --path game -s addons/gut/gut_cmdln.gd` | repo root | PASS | 60/60 scripts, 501/501 tests passed, 50,190 asserts (94.143s); 0 `vercel.app` requests in GUT log |
| `godot --headless --path game --export-release "Web" ../build/web/index.html` | repo root | PASS | Exited with code 0, exported to `build/web/index.html` |

## Live Web Build Check (`http://localhost:8060`)

- **Setup:** Served exported `build/web/` at `http://localhost:8060` and playtested in browser.
- **NPC Reply:** Asked Linh `"What were you working on for release 2.3?"`.
  - `OPTIONS https://offshore-crisis-backend.vercel.app/npc-reply` → HTTP `204` (`access-control-allow-origin: http://localhost:8060`).
  - `POST https://offshore-crisis-backend.vercel.app/npc-reply` → HTTP `200` (`{"ok":true,"reply":{"line":"Mainly the monthly export and the invoice search. It was a tight release, so we didn't have much room.","revealed_fact_ids":[]}}`).
  - Dialogue panel rendered the live AI line, added `"✓ "` to the question button, and advanced the clock by 15 minutes, with 0 console/network errors.
- **Report Grading (in default 15-min web run):** Not driven to 17:00 in this browser pass; live production `/grade-report` was verified in QA for PR #37 (`qa-backend-grade-report.md`) and end-to-end in owner run (`notes.md`: `[grade] source=ai attempts=1`).

## Acceptance Criteria (`WHEN ... THEN ...` Scenarios)

### `specs/npc-ai-reply/spec.md`

| Requirement | Scenario | Status | Evidence |
|---|---|---|---|
| Shipped backend address | Shipped NPC reply address | PASS | `game/tests/unit/test_ai_config.gd` — `test_shipped_npc_reply_address` (`https://offshore-crisis-backend.vercel.app/npc-reply`) |
| Shipped backend address | Tests stay offline | PASS | `game/tests/unit/test_offline_suite.gd` — `test_suite_runs_with_an_offline_ai_config` (`tests/gut_pre_run.gd` clears `backend_url`); `game/tests/integration/test_dialogue_panel.gd` — `test_asking_shows_the_answer_and_marks_it`; 0 `vercel.app` requests in GUT log |

### `specs/report-grading/spec.md`

| Requirement | Scenario | Status | Evidence |
|---|---|---|---|
| Shipped grade address | Shipped grade address | PASS | `game/tests/unit/test_ai_config.gd` — `test_shipped_grade_address_shares_the_host` (`https://offshore-crisis-backend.vercel.app/grade-report`) |
| Shipped grade address | Tests grade offline | PASS | `game/tests/unit/test_offline_suite.gd` — `test_suite_runs_with_an_offline_ai_config` (`tests/gut_pre_run.gd` clears `grade_url`); 0 `vercel.app` requests in GUT log |

## Issues

None.

## Verdict

**PASS** — OpenSpec validation, offline GUT suite (501/501), Web export, and live web-build NPC reply against production all passed with no issues.
