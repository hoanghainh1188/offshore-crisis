# Tasks

## 1. Backend scaffold, game data and request validation (test-first)

- [ ] 1.1 Create `backend/` as a Node + TypeScript project:
  - `package.json` with `test`, `sync-data` and `prompt-test` scripts;
  - `tsconfig.json`;
  - `vercel.json` with the rewrite `/npc-reply` → `/api/npc-reply`;
  - deps `@anthropic-ai/sdk`, `zod`; dev deps `typescript`, `vitest`, `@types/node`.
  Verify `npm install` and `npx tsc --noEmit` succeed in `backend/`.
- [ ] 1.2 Write a failing sync test in `backend/test/game-data-sync.test.ts`: every file in
  `game/dialogue/dialogue_offline.json` and `game/case/templates/*.json` has a
  byte-identical copy in `backend/data/`, and a mismatch names the file. Then implement
  `backend/scripts/sync-data.ts` and run it. Verify the test passes, and fails after
  editing one copied line by hand (then revert).
- [ ] 1.3 Write failing tests in `backend/test/validate-request.test.ts`:
  - missing `question_id` → 400;
  - extra `question_text` field → 400;
  - non-JSON → 400;
  - body > 2 KB → 400/413;
  - 4 history entries → 400;
  - `GET` → 405;
  - unknown question → `unknown_id`;
  - a `fact_id` from another question → `unknown_id`;
  - `minh` with `defensive` → `unknown_id`;
  - bad history entry → `unknown_id`.
  Verify they fail.
- [ ] 1.4 Implement `backend/src/game-data.ts` (load `data/`, lookups),
  `backend/src/validate-request.ts` (strict zod schema, size cap, id resolution), and the
  method check in `backend/api/npc-reply.ts`. Verify the 1.3 tests pass and no fake-model
  call is recorded for rejected requests.

## 2. Prompt build, model call, reply check, CORS and errors (test-first)

- [ ] 2.1 Write failing tests in `backend/test/build-prompt.test.ts`:
  - held fact → prompt has the "holds" line for the attitude and the fact text;
  - `fact_id: null` → the "does not hold" line and no fact text;
  - history entries add their question text and pre-written line;
  - for every NPC × question × attitude in the data, the prompt contains no variant id or
    description and no fact id or text other than the request's `fact_id`.
  Verify they fail, then implement `backend/src/build-prompt.ts` and verify they pass.
- [ ] 2.2 Write failing tests with a fake `ModelClient` in
  `backend/test/npc-reply.test.ts`:
  - valid request → 200 `{ ok: true, reply: { line, revealed_fact_ids } }` with no other
    reply fields;
  - extra tag → 502 `bad_model_output`;
  - missing held tag → 502 `bad_model_output`;
  - prose output → 502 `bad_model_output`;
  - line > 300 chars → 502 `bad_model_output`;
  - provider throws → 502 `provider_error`, without the provider message;
  - slow provider → `timeout`;
  - empty `ANTHROPIC_API_KEY` → 503 `not_configured`;
  - only one model call when the output is invalid;
  - allowed-origin `OPTIONS` → CORS headers;
  - other origin → 403;
  - no `Origin` header → 403, with no model call for either 403.
  Verify they fail.
- [ ] 2.3 Implement:
  - `backend/src/model-client.ts` (interface plus Anthropic implementation using
    `NPC_MODEL`, `max_tokens` 200, `MODEL_TIMEOUT_MS`, no retry);
  - `backend/src/check-reply.ts` (exact tags);
  - `backend/src/cors.ts` (`ALLOWED_ORIGINS`, `Origin` required);
  - the `{ ok, reply | error }` envelope in `api/npc-reply.ts`.
  Verify all `npm test` tests pass.
- [ ] 2.4 Add one log line per request (status, error code, duration ms). Add a test that
  the logged line contains neither the API key value, the prompt text nor the request
  body. Verify `npm test` passes.

## 3. Prompt v1, test set, env and docs

- [ ] 3.1 Write:
  - `prompts/npc-reply/v1/system.md` with the D2 rules: rephrase `base_line` only, keep
    the attitude, ≤ 2 sentences, no new holders, names, dates or numbers, never name the
    root cause, JSON only;
  - `schema.json`;
  - `prompts/npc-reply/README.md` with the versioning rule: a new folder per change, never
    edit a shipped version.
  Make the backend load the folder named by `NPC_PROMPT_VERSION` (default `v1`). Verify a
  test loads v1 and fails clearly for a missing version.
- [ ] 3.2 Write failing unit tests for `backend/src/prompt-checks.ts`: `max_sentences`,
  `exact_tags`, `banned_phrases`, `no_new_names`, `no_new_numbers`. Use pass and fail
  examples taken from real lines. Implement the checks and verify the tests pass.
- [ ] 3.3 Write `prompts/npc-reply/v1/tests/cases.json` with ≥ 8 id-based cases covering:
  - all five attitudes (defensive, honest, nervous, protective, indirect);
  - a held fact;
  - a not-held answer;
  - a root-cause-tempting question;
  - one case with history.
  Also write `tests/config.json` (`runs_per_case: 3`, `min_case_pass_rate: 0.67`). Add a
  vitest check that every case parses, its ids resolve in `backend/data/`, and it names
  known checks. Verify `npm test` passes with no API key set.
- [ ] 3.4 Implement `backend/scripts/prompt-test.ts` (`npm run prompt-test`):
  - read a local `backend/.env`;
  - run each case `runs_per_case` times against the real model with the same prompt build
    and checks as the endpoint;
  - print one line per run;
  - print a summary: per-case pass rate, overall fallback rate, threshold met yes/no.
  Verify by running it with Harry's local key. Record the summary in `notes.md`, and log
  each failing pattern in `ai-failures/` (skip with a note if no key is available).
- [ ] 3.5 Update `.env.example`:
  - `ANTHROPIC_API_KEY=` (empty);
  - `NPC_MODEL=claude-haiku-5-5`;
  - `NPC_PROMPT_VERSION=v1`;
  - `ALLOWED_ORIGINS=http://localhost:8060`;
  - `MODEL_TIMEOUT_MS=7000`.
  Rewrite `backend/README.md` to cover:
  - the endpoint contract;
  - env vars;
  - local run, with a curl example that includes `Origin`;
  - `npm run sync-data`;
  - deploy steps;
  - the deploy gate: rate-limit rule and spend limit confirmed first.
  Verify `git grep -n "sk-ant"` finds nothing and `git check-ignore backend/.env` shows
  `.env` is still ignored.
- [ ] 3.6 Update GDD §7 (the request is ids, the backend looks up text, the reply has no
  `tone`, an unknown or missing tag means fallback) and §13 (`/npc-reply` takes ids only;
  `Origin` required). Verify no other GDD section changes.

## 4. Verification

- [ ] 4.1 Run `npm test` in `backend/` (includes the sync test), `npx tsc --noEmit`, and
  `openspec validate backend-npc-reply --strict`. Run the GUT suite headless to confirm
  `game/` is untouched. Verify zero failures and record the results in `notes.md`.
- [ ] 4.2 Run `vercel dev` (or a local Node call of the handler) and send:
  - one valid curl request with an allowed `Origin`;
  - one with no `Origin`;
  - one with an extra text field.
  Confirm 200 / 403 / 400 and that the logs hold no prompt or key.
- [ ] 4.3 Code review of `backend/` and `prompts/`, with a security focus: secrets, CORS,
  input limits, prompt content, log content. Fix CRITICAL/HIGH findings, then re-run 4.1.

## Workflow follow-up

- Harry:
  - create the Vercel project from `backend/` and set env vars (API key only in Vercel);
  - add a Vercel Firewall rate-limit rule for `/npc-reply` (check the plan supports it);
  - set an Anthropic spend limit;
  - deploy.
- Antigravity QA against the "When … then …" scenarios in `specs/ai-backend`.
- Archive the change after verification passes and merge `change/backend-npc-reply` into
  `main`.
- Then propose `game-ai-client` (see `notes.md` for the items moved there) with its own
  issue.
