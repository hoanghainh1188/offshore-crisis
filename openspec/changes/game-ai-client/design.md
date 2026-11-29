# Design

## Context

- `GameState.ask_question` (`game/game_state.gd`) is synchronous: it picks the answer with
  `DialogueRules.answer`, marks the question asked, reveals the fact, then advances the
  clock. `DialoguePanel._ask` shows `answer.text` at once.
- `RunClock` already supports named pauses (`pause(reason)` / `resume(reason)`), and
  `advance_minutes` applies even while paused. The only autoload today is `GameState`.
- `POST /npc-reply` (spec `ai-backend`) takes
  `{ template_id, npc_id, attitude, question_id, fact_id | null, history }` and answers
  `{ ok: true, reply: { line, revealed_fact_ids } }` or `{ ok: false, error }`. It needs
  an allowed `Origin`; the web build always sends one.
- The web export has `thread_support=false`. `HTTPRequest` works there (it uses the
  browser's fetch), so no threads are needed.
- Existing GUT tests drive `ask_question` and the panel directly; they must keep passing
  with the default empty `backend_url`.

## Goals / Non-Goals

**Goals:**
- The AI can change only the wording. Reveal, time cost and "asked" state come from the
  game, decided before any request.
- Every path (no URL, budget used, success, each failure, close while waiting, stale
  reply) is testable headless with a fake transport, no network.
- `main` stays playable: with an empty `backend_url` behaviour is the same as today.

**Non-Goals:**
- Retry, streaming, caching AI lines across runs, or showing an "AI" badge.
- Any change to the backend contract.

## Decisions

### D1. `AIClient` is transport only
`game/ai/ai_client.gd`, registered as the `AIClient` autoload. API:
- `send_npc_reply(body: Dictionary) -> int` returns a request id;
- signal `npc_reply_finished(request_id: int, result: NpcReplyResult)`, where the result
  holds either a reply (`line`, `revealed_fact_ids`) or an error code.

It owns the timeout and maps failures to codes: `network`, `timeout`, `http_<status>`,
`bad_json`, and the backend's own `error` value for `ok: false`. It never reads
`GameState` or the clock.
- Why: AGENTS.md §10 allows the `AIClient` autoload and prefers signals across systems.
  Keeping game rules out of it means its tests are about HTTP only.
- The actual HTTP is behind a small transport object (`HttpTransport` using an
  `HTTPRequest` child). Tests set `AIClient.transport` to a `FakeTransport` that answers
  with a chosen status and body, now or after a delay.
- Alternative: a node per NPC panel. Rejected: the budget and stale-reply logic would
  then be spread over scenes.

### D2. AI settings in a Resource
`game/ai/ai_config.gd` (`AIConfig`) with `backend_url: String = ""`,
`timeout_seconds: float = 8.0`, `run_call_budget: int = 40`, saved as
`game/ai/ai_config.tres`. Balance values stay in data (AGENTS.md §10). Setting the real
URL later is a data change logged in `playtest/tuning-log.md`.

### D3. Pure request builder and reply check
- `NpcReplyRequest.build(template, sheet, npc_id, question, asked_to_npc) -> Dictionary`.
  `asked_to_npc` is the list of earlier questions asked to this NPC this run. It reuses
  the holds rule from `DialogueRules` so `fact_id` cannot drift from the shown answer.
- `NpcReplyCheck.accepts(result, expected_reveal: Array[StringName]) -> bool`: line 1–300
  characters and an exact id-set match.
- Both are static and pure, so unit tests can sweep every NPC, question and seed. This
  mirrors the server's check (defence in depth).

### D4. Two-step ask in `GameState`
- `begin_ask(npc_id, question) -> PendingAsk` holds the pre-written answer
  (`DialogueAnswer`), whether the question is new, and the expected reveal. It does not
  reveal or advance time.
- `finish_ask(pending, shown_text)` marks the question asked, reveals the fact, stores
  `shown_text` in `shown_lines[question_id]`, then advances the clock. This is the same
  order as today: reveal before cost, so a question that ends the day still counts what
  was learned.
- `ask_question` stays as `begin_ask` plus `finish_ask` with the pre-written text, so the
  existing tests and callers keep working.
- Budget: `ai_calls_used: int` in `GameState`, reset by `reset_run` and `start_case`.
  `can_request_ai()` checks the URL and the budget.

### D5. The panel drives the wait
`DialoguePanel._ask`:
1. Re-asked question: show `shown_lines[question_id]`. No request.
2. New question, `can_request_ai()` false: `finish_ask` with the pre-written text.
3. Otherwise: show the waiting indicator, `clock.pause(&"ai_wait")`, count the call, send,
   and remember the request id. Question buttons do nothing while pending.
4. On `npc_reply_finished` with the current id: pick the AI line if `NpcReplyCheck`
   accepts it, otherwise the pre-written text, and log the fallback. Then `resume`,
   `finish_ask` and show the line.
5. Close or Esc while pending: `resume`, `finish_ask` with the pre-written text, and clear
   the current id, so a late reply with that id is ignored.
- Why the panel and not `AIClient`: the panel already owns the ask flow, and the pause
  needs to end exactly when the ask finishes. The `ai_wait` reason name matches the
  existing comment in `RunClock.advance_minutes`.

### D6. Logging
One `print` line per fallback: `[ai] fallback <npc_id> <question_id> reason=<code>`, with
`reason=check_failed` for a failed reply check. No body, line or URL in logs. Success logs
nothing.

### D7. Deploy gate
`ai_config.tres` ships with `backend_url = ""`. The real URL is set only after Harry
confirms the Vercel rate-limit rule and the Anthropic spend limit, and the itch.io origin
is in `ALLOWED_ORIGINS`.

## Risks / Trade-offs

- [Wait feels slow] → 8 s timeout and the paused clock keep it fair. Tune the timeout in
  playtests.
- [Stale reply after close or a new run] → request ids; `reset_run` clears the pending id.
- [Budget spent on failures] → accepted: every sent request costs money on the server.
- [Size] This is close to the 4-hour limit. If it runs over, split the panel waiting state
  (tasks group 3) into its own change.
- [Web CORS] Only testable after deploy; QA round 2 covers it with the itch.io origin.

## Migration Plan

1. Merge with `backend_url` empty: no network calls, gameplay unchanged.
2. After the deploy gate, set `backend_url` in `ai_config.tres`, log it in the tuning log,
   export the web build and playtest.

Rollback: set `backend_url` back to empty.

## Open Questions

- The itch.io origin for `ALLOWED_ORIGINS` (known after the first upload).
