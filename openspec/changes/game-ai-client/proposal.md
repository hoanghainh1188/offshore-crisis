# Proposal

Owner: Claude Code

## Why

`backend-npc-reply` is merged: `POST /npc-reply` can rephrase a pre-written answer in the
NPC's voice and checks the reply before it leaves the server. Nothing in the game calls it
yet, so NPCs still repeat the same lines every run. This change wires the game to the
backend while keeping the game fully in charge of truth, time and reveals. It ships with
an empty `backend_url`, so the game only talks to the backend after Harry confirms the
deploy gate.

## What Changes

- **New `AIClient` autoload, transport only.** It sends one request, enforces the
  timeout, and emits a signal with the parsed result or an error code. It never touches
  `GameState`, the clock, or the Truth Sheet. `AIClient` is already on the allowed
  autoload list in AGENTS.md §10. Registering it changes `game/project.godot` (one
  `[autoload]` line), which this change asks for explicitly.
- **AI settings are data.** A new `game/ai/ai_config.tres` holds `backend_url` (empty by
  default), `timeout_seconds` (8) and `run_call_budget` (40).
- **Ids-only request.** A pure builder makes
  `{ template_id, npc_id, attitude, question_id, fact_id | null, history }`, matching the
  `ai-backend` spec. `fact_id` is the question's fact only when this NPC holds it in the
  Truth Sheet. `history` holds the last 3 questions already asked to this NPC as
  `{ question_id, fact_id }` pairs.
- **Strict game-side reply check.** The AI line is shown only when the reply is
  `ok: true`, the line is 1–300 characters, and `revealed_fact_ids` equals the expected
  reveal exactly. Any extra or missing id means fallback; ids are never dropped silently.
- **Two-step ask.** `GameState.begin_ask` decides the pre-written answer, reveal and cost
  up front. `GameState.finish_ask` applies the reveal and the time cost once, after a line
  is shown. The panel shows a waiting state while a reply is pending.
- **Clock paused while waiting.** The run clock is paused with reason `ai_wait` while a
  request is pending, and resumed when the ask finishes for any reason.
- **Per-run budget and timeout.** Every sent request counts against the run's budget.
  When the budget is used up, or `backend_url` is empty, the pre-written answer is shown at
  once with no request.
- **Fallback on any failure** (network, timeout, non-200, not JSON, `ok: false`, failed
  check), logging only `[ai] fallback <npc_id> <question_id> reason=<code>`.
- **Re-ask shows the first shown line**, AI or pre-written, with no request and no cost.
- **Esc or Close while waiting** closes the panel and finishes the ask with the
  pre-written answer. A late reply is ignored.
- **No clue board while waiting.** The board key does nothing while a reply is pending,
  so the paused clock cannot be used as free thinking time.
- **Run reset while waiting** drops the pending ask: nothing revealed, no time charged.

Out of scope:
- Setting a real `backend_url`. That is a one-line data change made after the deploy gate
  (rate-limit rule and spend limit confirmed). It is logged in `playtest/tuning-log.md`.
- Any backend or prompt change, `/grade-report`, free-text questions, streaming.
- Showing the player that a line came from the AI.
- Native (editor and PC) builds reaching the backend. They send no `Origin` header, so
  the backend answers 403 and the game falls back. A later PC-build change will send a
  fixed `Origin` (e.g. `app://offshore-crisis`) and add it to `ALLOWED_ORIGINS`.

## Capabilities

### New Capabilities

- `npc-ai-reply`: the game side of AI phrasing, covering:
  - when a request is sent (first ask, URL set, budget left);
  - the ids-only request and its history;
  - the reply check against the expected reveal;
  - the waiting state and the `ai_wait` clock pause;
  - timeout, per-run budget, fallback and its log line;
  - re-ask showing the first shown line;
  - dropping a pending ask when the run is reset.

### Modified Capabilities

- `npc-dialogue`:
  - "Answer follows the Truth Sheet and attitude": the shown text may be an AI phrasing,
    but which answer applies and what it reveals still follows the Truth Sheet.
  - "Asking costs in-game time once": re-ask shows the line shown the first time, and the
    clock is paused while an AI reply is pending.
- `clue-board`: "Board key opens and closes the board anywhere in the investigation": the
  key does nothing while an AI reply is pending.

## Impact

- New: `game/ai/` (`ai_client.gd`, `ai_config.gd`, `ai_config.tres`,
  `npc_reply_request.gd`, `npc_reply_check.gd`, transport scripts), GUT tests in
  `game/tests/unit/` and `game/tests/integration/`.
- Changed: `game/game_state.gd` (two-step ask, budget, shown lines, `reset_run`),
  `game/dialogue/dialogue_panel.gd` and its scene (waiting state),
  `game/clue_board/clue_board.gd` (ignore the key while a reply is pending), `game/project.godot`
  (the `AIClient` autoload only).
- Docs: GDD §7 and §13 if their wording differs from the final behaviour.
- No backend, prompt or export preset changes. With the default empty `backend_url` the
  game behaves as today, apart from the re-ask and two-step internals, which the existing
  dialogue tests keep covered.
