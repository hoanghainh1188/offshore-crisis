# Design

## Context

- `GameState.ask_question()` is synchronous today: `DialogueRules.answer()` picks the
  pre-written line and the fact to reveal, then the fact is revealed and the clock advanced.
  `DialoguePanel._ask()` shows the text right away.
- `RunClock` already supports named pause reasons (`pause(&"x")` / `resume(&"x")`), and
  `advance_minutes()` works while paused.
- `backend/` holds only a README. `prompts/` is empty. The only autoload is `GameState`;
  AGENTS.md §10 allows `AIClient`.
- The game ships as a web build on itch.io, so HTTP goes through the browser (CORS applies)
  and the build itself is public — nothing in it may be secret.
- The repo is public, so the endpoint URL is effectively public too.

## Goals / Non-Goals

**Goals:**
- Keep `DialogueRules` the single source of "holds / reveals". The AI only rewrites text.
- Keep the offline path byte-for-byte the same when no backend URL is set (all existing
  GUT tests stay green without edits, except where they assert synchronous internals).
- Make every AI branch testable headless with a fake transport — no network in GUT.

**Non-Goals:**
- Streaming, retries, response caching across runs, or a server-side session store.
- Hard abuse protection (accounts, tokens). We rely on origin checks, size caps, token
  caps and a Vercel Firewall rate-limit rule set up by hand.

## Decisions

### D1. The game decides the reveal; the AI tag must agree or we fall back
The game computes the expected reveal with `DialogueRules.answer()` before calling the AI.
The slice sent to the AI is exactly that one fact (or empty). After filtering the tags to
the slice, the reply is used only if the kept tags equal the expected reveal.
- Why: pillar 2 ("the game owns the truth") and the `npc-dialogue` reachability guarantee
  (every chain fact reachable for seeds 1–300) must not depend on the model. If the model
  "forgets" to reveal, showing its line while revealing the fact would make the clue
  appear from a line that does not say it; showing its line without revealing would break
  reachability. Falling back to the pre-written line keeps text and reveal in sync.
- Alternative: trust the model's tags (filtered to all facts the NPC holds). Rejected —
  lets the AI reveal facts early, skipping the unlock design, and breaks determinism.
- Alternative: send all facts the NPC holds for richer answers. Rejected for now — the
  line could mention a second fact in text that the game never reveals.

### D2. Asking becomes a two-step flow in `GameState`
Split `ask_question()` into `begin_ask(npc_id, question) -> PendingAsk` and
`finish_ask(pending, shown_line)`. `begin_ask` computes the pre-written answer and the
expected reveal and marks nothing yet. `finish_ask` stores the shown line, marks the
question asked, reveals, then advances the clock (same order as today: reveal first so a
day-ending question still counts). The old `ask_question()` stays as a thin synchronous
wrapper (`begin` + `finish` with the pre-written line) so existing tests and the offline
path keep working.
- Alternative: make `ask_question()` itself `await`. Rejected — every caller and test
  would turn into a coroutine.

### D3. `AIClient` autoload owns transport, budget and timeout
`AIClient.request_npc_reply(request: Dictionary) -> AIResult` (awaitable; emits a
`finished` signal internally). It:
1. Returns `fallback(reason="offline")` at once when `backend_url` is empty.
2. Returns `fallback("over_budget")` when `calls_used >= call_budget`; else increments.
3. Pauses the clock with `&"ai_wait"`, sends via an `HTTPRequest` child with
   `timeout = request_timeout_seconds`, and always resumes `&"ai_wait"` in one exit path.
4. Parses JSON, checks the envelope, and hands the reply to `NpcReplyValidator`.
A `transport` property (default: the real `HTTPRequest` sender) lets GUT inject a fake
that returns canned status/body after a chosen delay. `reset_run()` on `GameState` also
resets `AIClient.calls_used`.
- Why an autoload: budget is per run and must survive screen swaps, like `GameState`.

### D4. Validation lives in a pure class
`NpcReplyValidator.check(reply: Dictionary, slice_ids: Array[StringName],
expected: StringName) -> String` returns `""` for OK or a reason code (`empty_line`,
`line_too_long`, `bad_shape`, `reveal_mismatch`). Pure, so every branch is unit-tested.
The backend does the same filtering (defence in depth), but the game never trusts it.

### D5. Panel waiting state and cancel
`DialoguePanel._ask()` becomes async: it shows a waiting indicator ("…") in the answer
label, sets a `_pending` flag that makes question buttons no-ops, then awaits the result.
On close while pending it calls `AIClient.cancel()` (which resumes `ai_wait` and makes the
late reply a no-op via a request id) and finishes the ask with the pre-written line. A
stale result (request id does not match, or run was reset) is dropped.

### D6. Data file for AI settings
`game/ai/ai_tuning.tres` (`AITuning` Resource): `backend_url` (shipped empty → offline),
`call_budget = 40`, `request_timeout_seconds = 8.0`, `history_pairs = 3`. Setting the real
URL is a data change done when the backend is deployed (tuning-log entry). Not a secret:
the URL is public by nature.
- Alternative: project setting or export preset. Rejected — AGENTS.md forbids changing
  those outside a change that asks for it, and data files are the project's tuning path.

### D7. Backend shape
- Vercel Function `backend/api/npc-reply.ts`, with a `vercel.json` rewrite so the public
  path is `/npc-reply`. Logic in `backend/src/` (`validate-request.ts`, `call-model.ts`,
  `filter-reply.ts`, `cors.ts`), so tests import plain functions.
- `zod` schemas for request and model output. `@anthropic-ai/sdk` with model from
  `NPC_MODEL` (default `claude-haiku-5-5`, the cheapest current model; switch only if prompt
  tests fail). Provider is behind a `ModelClient` interface so tests use a fake.
- Response envelope `{ ok, reply | error }` (project rule: consistent API envelope).
- Env vars: `ANTHROPIC_API_KEY`, `NPC_MODEL`, `NPC_PROMPT_VERSION` (default `v1`),
  `ALLOWED_ORIGINS` (comma list, e.g. the itch.io HTML5 host and `http://localhost:8060`),
  `MODEL_TIMEOUT_MS` (default 7000, below the game's 8 s).
- Logs: one line per request — status code, error code, duration ms. No prompt, no key.

### D8. Prompt files and tests
`prompts/npc-reply/v1/system.md` holds the hard rules (GDD §7: slice only, never name the
root cause, stay in attitude, ≤ 2 sentences, JSON only). `schema.json` is the output
shape. `tests/cases.json` holds ≥ 8 cases: input + checks (`max_sentences`,
`reveals_subset_of_slice`, `must_reveal`, `banned_phrases`). Offline: vitest checks the
files parse and each case's checks only reference its own slice. Live: `npm run
prompt-test` (needs a local `backend/.env`) sends each case once and prints pass/fail.
Prompt results go into the change notes; model mistakes go into `ai-failures/`.

## Risks / Trade-offs

- [Public endpoint can be abused and run up cost] → origin allowlist, 8 KB body cap,
  200-token output cap, one attempt per request, game-side budget, plus a Vercel Firewall
  rate-limit rule and a provider spend limit set by Harry (task 7.x). Origin checks only
  stop browsers; a script can fake headers — accepted for a portfolio MVP.
- [Model leaks the root cause in text] → the request never contains the root cause; the
  slice holds at most one fact; prompt tests include a tempting question.
- [Frequent fallbacks make the AI feel pointless] → log reasons; track the fallback rate
  in the live prompt check and the playtest notes before tuning.
- [Waiting feels slow on web] → clock pauses (no penalty), 8 s cap, waiting indicator.
- [Async panel code breaks existing tests] → keep synchronous `ask_question()` wrapper and
  an empty shipped `backend_url`, so the offline path is the default in every test.
- [Cold starts on Vercel] → covered by the timeout + fallback; no warm-up needed for MVP.

## Migration Plan

1. Merge with `backend_url` empty: the shipped game behaves exactly as today.
2. Harry creates the Vercel project from `backend/`, sets env vars, adds the rate-limit
   rule, and deploys.
3. Run `npm run prompt-test` against the deployed model; record results.
4. Set `backend_url` in `ai_tuning.tres` (tuning-log entry), export web, playtest.
Rollback: clear `backend_url` (data change) — the game is offline again with no code
change.

## Open Questions

- Which exact itch.io origin the HTML5 build is served from (needed for
  `ALLOWED_ORIGINS`); known only after the first upload.
- Whether the waiting indicator needs a short animation; tune in playtest.
