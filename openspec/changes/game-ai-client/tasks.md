# Tasks

## 1. Data, request builder and reply check (test-first)

- [ ] 1.1 Add `game/ai/ai_config.gd` (`AIConfig`: `backend_url` empty, `timeout_seconds`
  8.0, `run_call_budget` 40) and `game/ai/ai_config.tres`. Verify a unit test loads it
  with these defaults.
- [ ] 1.2 Write failing unit tests in `game/tests/unit/test_npc_reply_request.gd`:
  - holds → `fact_id` is the question's fact; not held → `null`;
  - body keys are exactly the six contract fields;
  - history: same NPC only, oldest first, last 3, holds rule per entry; empty for a first
    question;
  - over every NPC, question and 20 seeds, the body has no text and no fact id other
    than its own `fact_id` and history `fact_id`s.
  Implement `game/ai/npc_reply_request.gd` and verify they pass.
- [ ] 1.3 Write failing unit tests in `game/tests/unit/test_npc_reply_check.gd`: exact
  match accepted; extra id, missing id, duplicate id, non-string id, non-string line,
  empty line and a 301-character line rejected.
  Implement `game/ai/npc_reply_check.gd` and verify they pass.

## 2. AIClient transport (test-first)

- [ ] 2.0 Write failing unit tests in `game/tests/unit/test_npc_reply_result.gd` for the
  pure `NpcReplyResult.from_response`: `RESULT_SUCCESS` + 200 + valid body, 503, 200 not
  JSON, `ok: false` with a known code, `ok: false` with an unknown or very long code
  (`unknown_error`), `RESULT_TIMEOUT` (`timeout`), `RESULT_CANT_CONNECT` and other
  results (`network`). Implement it and verify they pass.
- [ ] 2.1 Write failing tests in `game/tests/unit/test_ai_client.gd` with a
  `FakeTransport`:
  - 200 `ok: true` → result with `line` and `revealed_fact_ids`;
  - 503 → `http_503`; 200 not JSON → `bad_json`; `ok: false` → the backend error code;
    network error → `network`;
  - no answer within the timeout → `timeout`, and a later answer emits nothing;
  - request ids are unique and every result carries its id.
- [ ] 2.2 Implement `game/ai/ai_client.gd`, `game/ai/npc_reply_result.gd`, the
  `HttpTransport` (`HTTPRequest` child, POST JSON with the URL from `AIConfig`) and the
  test `FakeTransport`. Register `AIClient` in `game/project.godot` (one `[autoload]`
  line, no other project setting). Verify 2.1 passes.

## 3. Two-step ask, budget and panel waiting state (test-first)

- [ ] 3.1 Write failing tests in `game/tests/unit/test_game_state_ask.gd`:
  - `begin_ask` reveals nothing and costs no time;
  - `finish_ask` reveals once, then advances the clock, and stores the shown line;
  - re-ask returns the stored line with no cost;
  - `ai_calls_used` resets on `reset_run` and `start_case`;
  - a reset while an ask is pending reveals nothing and charges nothing in the new run;
  - `can_request_ai()` is false with an empty URL or a used-up budget.
  Implement in `game/game_state.gd`, keeping `ask_question` as begin plus finish. Verify
  the new tests and the whole existing GUT suite pass.
- [ ] 3.2 Write failing integration tests in
  `game/tests/integration/test_dialogue_ai.gd` (fake transport, test URL set in a
  config copy):
  - valid reply → AI line shown, fact revealed, time cost once;
  - extra or missing tag, 503, timeout → pre-written line plus one `[ai] fallback` line
    with the right reason;
  - waiting indicator shown and question buttons ignored while pending;
  - clock paused by `ai_wait` while pending, and not paused after reply, error, timeout or
    close;
  - 5 s wait at 10:00 → 10:15 after the answer;
  - Esc while pending → panel closed, ask finished with the pre-written line, and a late
    reply changes nothing;
  - budget 2 → third new question sends no request; a new run sends again;
  - empty URL → no request; re-ask → stored AI line, no request;
  - unknown server error code → logged as `unknown_error`;
  - board key while pending → no board opens; board key with the panel open and nothing
    pending → board opens;
  - run reset while pending → nothing revealed, not paused, late reply ignored.
- [ ] 3.3 Implement the panel flow in `game/dialogue/dialogue_panel.gd` (including
  `is_waiting()` and dropping the pending ask in `_exit_tree` and on run reset) and the
  waiting indicator in `dialogue_panel.tscn`. Give `ClueBoard` an `is_blocked` callable
  from `OfficeRoom`. Verify 3.2 and the existing clue board tests pass.
  Stop rule: if group 3 is not done by the end of the second session, stop and split the
  rest into its own change.

## 4. Docs and verification

- [ ] 4.1 Update GDD §7 and §13 only where they differ from the final behaviour (two-step
  ask, strict check, `ai_config.tres`). Verify no other section changes.
- [ ] 4.2 Run the full GUT suite headless, `openspec validate game-ai-client --strict`,
  and the web export. Verify zero failures and record results in `notes.md`.
- [ ] 4.3 Manual check against the local backend, using the **web export** served at
  `http://localhost:8060` (the editor and native builds send no `Origin` and always get
  403): `vercel dev` in `backend/`, set a local `backend_url` in a copy of the config (not
  committed), ask one question in each of the five NPC panels, and confirm AI lines and a
  fallback when the backend is stopped. Skip with a note if the Vercel project is not
  linked yet.
- [ ] 4.4 Code review of `game/ai/`, `game_state.gd` and the panel: no text in requests,
  no reply text in logs, the pause always released. Fix CRITICAL/HIGH findings, then
  re-run 4.2.

## Workflow follow-up

- Antigravity QA against the "When … then …" scenarios in `specs/npc-ai-reply` and
  `specs/npc-dialogue`.
- After the deploy gate: set the real `backend_url`, log it in `playtest/tuning-log.md`,
  and playtest the web build.
