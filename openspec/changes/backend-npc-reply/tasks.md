# Tasks

Split point: groups 1–3 (backend + prompt) can ship as PR 1, groups 4–6 (game client)
as PR 2, if the change runs past one session.

## 1. Backend scaffold and request validation (test-first)

- [ ] 1.1 Create `backend/` as a Node + TypeScript project (`package.json` with `test` and `prompt-test` scripts, `tsconfig.json`, `vercel.json` rewrite `/npc-reply` → `/api/npc-reply`, deps `@anthropic-ai/sdk`, `zod`, dev deps `typescript`, `vitest`, `@types/node`); verify `npm install` and `npx tsc --noEmit` succeed in `backend/`.
- [ ] 1.2 Write failing vitest tests in `backend/test/validate-request.test.ts` for: missing question → 400, non-JSON → 400, body > 8 KB → 400/413, 7 history turns → 400, 4 slice facts → 400, `GET` → 405; verify they fail.
- [ ] 1.3 Implement `backend/src/validate-request.ts` (zod schema, size cap) and the method check in `backend/api/npc-reply.ts`; verify the 1.2 tests pass and no fake-model call is recorded for rejected requests.

## 2. Model call, reply filtering, CORS and errors (test-first)

- [ ] 2.1 Write failing tests with a fake `ModelClient` in `backend/test/npc-reply.test.ts`: valid request → 200 `{ ok: true, reply }`; invented fact id dropped; prose output → 502 `bad_model_output`; provider throws → 502 `provider_error` without the provider message; slow provider → `timeout`; empty `ANTHROPIC_API_KEY` → 503 `not_configured`; only one model call when output is invalid; allowed-origin `OPTIONS` → CORS headers; other origin → 403 with no model call; verify they fail.
- [ ] 2.2 Implement `backend/src/model-client.ts` (interface + Anthropic implementation using `NPC_MODEL`, `max_tokens` 200, `MODEL_TIMEOUT_MS`, no retry), `backend/src/filter-reply.ts`, `backend/src/cors.ts` (`ALLOWED_ORIGINS`), and the `{ ok, reply | error }` envelope in `api/npc-reply.ts`; verify all `npm test` tests pass.
- [ ] 2.3 Add one log line per request (status, error code, duration ms) and a test that asserts the logged line contains neither the API key value nor the prompt text; verify `npm test` passes.

## 3. Prompt v1, test set, env and docs

- [ ] 3.1 Write `prompts/npc-reply/v1/system.md` (GDD §7 hard rules: slice only, never name the root cause, stay in attitude, ≤ 2 sentences, JSON only), `schema.json`, and `prompts/npc-reply/README.md` (versioning rule: new folder per change, never edit a shipped version); make the backend load the folder named by `NPC_PROMPT_VERSION` (default `v1`); verify a test loads v1 and fails clearly for a missing version.
- [ ] 3.2 Write `prompts/npc-reply/v1/tests/cases.json` with ≥ 8 cases covering all six attitudes, held fact, empty slice, and a root-cause-tempting question, each with checks (`max_sentences`, `must_reveal`, `reveals_subset_of_slice`, `banned_phrases`); add a vitest check that every case parses and its checks only name ids in its own slice; verify `npm test` passes with no API key set.
- [ ] 3.3 Implement `backend/scripts/prompt-test.ts` (`npm run prompt-test`): reads a local `backend/.env`, sends each case once to the real model, prints one pass/fail line per case and a summary; verify by running it with Harry's local key and recording the result in `notes.md` (skip with a note if no key is available).
- [ ] 3.4 Update `.env.example` with `ANTHROPIC_API_KEY=` (empty), `NPC_MODEL=claude-haiku-5-5`, `NPC_PROMPT_VERSION=v1`, `ALLOWED_ORIGINS=http://localhost:8060`, `MODEL_TIMEOUT_MS=7000`, and rewrite `backend/README.md` (endpoint contract, env vars, local run, deploy steps); verify `git grep -n "sk-ant"` finds nothing and `.env` stays ignored (`git check-ignore backend/.env`).

## 4. Game: AI data, validator and AIClient (test-first)

- [ ] 4.1 Add `game/ai/ai_tuning.gd` (`AITuning`: `backend_url`, `call_budget = 40`, `request_timeout_seconds = 8.0`, `history_pairs = 3`) and `ai_tuning.tres` with `backend_url` empty; verify a GUT unit test loads the shipped file with those defaults.
- [ ] 4.2 Write failing GUT unit tests `game/tests/unit/test_npc_reply_validator.gd` (unknown ids dropped, empty line, > 300 chars, bad shape, missing expected reveal, extra-but-dropped id OK) and `test_npc_reply_request.gd` (slice holds only the held question fact; empty when not held; no root cause id/description or other fact ids anywhere in the serialized request; history capped at 3 pairs); verify they fail.
- [ ] 4.3 Implement `game/ai/npc_reply_validator.gd` and `game/ai/npc_reply_request.gd` (static typing); verify the 4.2 tests pass.
- [ ] 4.4 Write failing GUT tests `game/tests/unit/test_ai_client.gd` with a fake transport: empty URL → `offline` with no send; budget 2 used → `over_budget` with no send; every send counts; `reset_run` restores the budget; `ai_wait` pause held during the fake delay and released on reply, HTTP 503, bad JSON, `ok: false`, timeout and `cancel()`; late reply after `cancel()` ignored; fallback log line format `[ai] fallback <npc> <question> reason=<code>` with no reply text; verify they fail.
- [ ] 4.5 Implement `game/ai/ai_client.gd` and register it as autoload `AIClient` in `game/project.godot` (one `[autoload]` line; no other setting changes); hook `GameState.reset_run()`/`start_case()` to reset the budget; verify the 4.4 tests pass.

## 5. Game: two-step ask and panel waiting state (test-first)

- [ ] 5.1 Write failing GUT tests in `game/tests/integration/test_asking.gd` and a new `test_dialogue_ai.gd`: AI line shown when valid; pre-written line shown on each fallback reason with the same reveal and office time as offline (same seed); office time unchanged during a 5 s fake wait and +15 right after; re-ask shows the stored first line with no send and no cost; Esc during wait finishes the ask with the pre-written answer, releases `ai_wait`, and ignores the late reply; question buttons are no-ops while pending; verify they fail.
- [ ] 5.2 Split `GameState.ask_question()` into `begin_ask()`/`finish_ask()` with a stored shown line per question, keeping `ask_question()` as the synchronous wrapper; verify all existing dialogue tests still pass unchanged.
- [ ] 5.3 Make `DialoguePanel._ask()` async (waiting indicator, pending guard, cancel on close, stale-result drop) using `AIClient`; verify the 5.1 tests and the full existing dialogue suite pass.

## 6. Verification

- [ ] 6.1 Run the full GUT suite headless (`godot --headless --path game -s addons/gut/gut_cmdln.gd`), `npm test` in `backend/`, and `openspec validate backend-npc-reply --strict`; verify zero failures and record results in `notes.md`.
- [ ] 6.2 Export the web build (`godot --headless --path game --export-release "Web" ../build/web/index.html`) with `backend_url` empty, serve it locally, ask a few questions and confirm the offline answers, reveals and costs are unchanged and the console has no errors; then point `backend_url` at a local `vercel dev` (`http://localhost:3000`), confirm an AI line appears, the clock holds while waiting, and stopping `vercel dev` makes the next new question fall back with a logged reason. Revert `backend_url` to empty before committing.
- [ ] 6.3 Code review of backend and game changes (security focus: secrets, CORS, input limits, log content); fix CRITICAL/HIGH findings; verify by re-running 6.1.

## Workflow follow-up

- Harry: create the Vercel project from `backend/`, set env vars (API key only in Vercel), add a Vercel Firewall rate-limit rule for `/npc-reply`, set a provider spend limit, deploy, then set `backend_url` in `ai_tuning.tres` as a logged tuning change.
- Antigravity QA against the "When … then …" scenarios in the three spec deltas.
- Archive the change after verification passes and merge `change/backend-npc-reply` into `main`.
