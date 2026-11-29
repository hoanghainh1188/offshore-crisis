# QA Report: `backend-npc-reply`

- **Commit:** `c7ef64b8fbe2d33fe54d33332c57a83007464189` (`c7ef64b`)
- **Spec:** `openspec/changes/backend-npc-reply/specs/ai-backend/spec.md`
- **Owner:** Claude Code
- **QA:** Antigravity
- **Date:** 2026-11-29

## Commands & Results

| Command | Directory | Result | Notes |
|---|---|---|---|
| `npm install` | `backend/` | PASS | 53 packages audited, 0 vulnerabilities |
| `npm test` | `backend/` | PASS | 9 test files passed, 100/100 tests passed (offline, fake model) |
| `npm run typecheck` | `backend/` | PASS | `tsc --noEmit` exited with code 0 |
| `npm run prompt-test` | `backend/` | SKIPPED | `backend/.env` does not exist locally |
| `openspec validate backend-npc-reply --strict` | repo root | PASS | `Change 'backend-npc-reply' is valid` |

## Security Checks

| Check | Command | Result | Notes |
|---|---|---|---|
| No leaked Anthropic keys | `git grep -n "sk-ant"` | PASS | Only matched instruction text in `openspec/changes/backend-npc-reply/tasks.md:113` |
| `.env` git-ignored | `git check-ignore backend/.env` | PASS | Printed `backend/.env` |
| Log hygiene | `backend/test/logging.test.ts` | PASS | 3/3 tests pass; verifies logs contain no API key, prompt text, request body, or provider error message |

## Acceptance Criteria (`WHEN ... THEN ...` Scenarios)

| Requirement | Scenario | Status | Evidence (Test / Output) |
|---|---|---|---|
| NPC reply endpoint | Valid request | PASS | `backend/test/npc-reply.test.ts` — `successful replies > returns 200 with only line and revealed_fact_ids`, `rejects extra reply fields such as tone` |
| NPC reply endpoint | Wrong method | PASS | `backend/test/validate-request.test.ts` — `request shape > rejects GET with 405` |
| Request holds ids only | Free text is rejected | PASS | `backend/test/validate-request.test.ts` — `request shape > rejects an extra free-text field` |
| Malformed requests are rejected | Missing field | PASS | `backend/test/validate-request.test.ts` — `request shape > rejects a missing question_id` |
| Malformed requests are rejected | Body too large | PASS | `backend/test/validate-request.test.ts` — `request shape > rejects a body larger than 2 KB`, `rejects a declared Content-Length over 2 KB before reading the body` |
| Malformed requests are rejected | Too much history | PASS | `backend/test/validate-request.test.ts` — `request shape > rejects more than 3 history entries` |
| Ids must exist and fit together | Unknown question | PASS | `backend/test/validate-request.test.ts` — `ids must exist and fit together > rejects an unknown question` |
| Ids must exist and fit together | Fact that does not belong to the question | PASS | `backend/test/validate-request.test.ts` — `ids must exist and fit together > rejects a fact that does not belong to the question` |
| Ids must exist and fit together | Attitude outside the pool | PASS | `backend/test/validate-request.test.ts` — `ids must exist and fit together > rejects an attitude with no line for the NPC`, `rejects an attitude outside the NPC's pool, even when a line exists for it` |
| Backend picks the pre-written base line | Base line for a held fact | PASS | `backend/test/build-prompt.test.ts` — `buildPrompt > uses the holds line and the fact text for a held fact` |
| Prompt rephrases the base line | Held fact | PASS | `backend/test/build-prompt.test.ts` — `buildPrompt > uses the holds line and the fact text for a held fact` |
| Prompt rephrases the base line | Not held | PASS | `backend/test/build-prompt.test.ts` — `buildPrompt > uses the not-held line and no fact text when fact_id is null` |
| Prompt rephrases the base line | No hidden truth in the prompt | PASS | `backend/test/build-prompt.test.ts` — `buildPrompt > never leaks variant data or other facts, for every NPC, question and attitude` |
| Reply is validated against the expected reveal | Model tags a fact it was not given | PASS | `backend/test/npc-reply.test.ts` — `bad model output > answers 502 bad_model_output for an extra tag, with one model call` |
| Reply is validated against the expected reveal | Model forgets the held fact | PASS | `backend/test/npc-reply.test.ts` — `bad model output > answers 502 bad_model_output for a missing held tag, with one model call` |
| Reply is validated against the expected reveal | Model returns prose instead of JSON | PASS | `backend/test/npc-reply.test.ts` — `bad model output > answers 502 bad_model_output for prose instead of JSON, with one model call` |
| Reply content adds no new information | Reply names a new person | PASS | `backend/test/npc-reply.test.ts` — `cheap content checks at runtime > answers 502 bad_model_output for a person the base line never names` |
| Reply content adds no new information | Reply adds a number | PASS | `backend/test/npc-reply.test.ts` — `cheap content checks at runtime > answers 502 bad_model_output for a number the base line never has` |
| Reply content adds no new information | Reply is too long | PASS | `backend/test/npc-reply.test.ts` — `cheap content checks at runtime > answers 502 bad_model_output for three sentences` |
| Backend data stays in sync with the game | Game data changed without sync | PASS | `backend/test/game-data-sync.test.ts` — `backend/data is in sync with the repo > copy of game/dialogue/dialogue_offline.json is identical (run \`npm run sync-data\` if not)` |
| Provider failures do not leak | No API key on the server | PASS | `backend/test/npc-reply.test.ts` — `provider failures > answers 503 not_configured when the API key is empty` |
| Provider failures do not leak | Provider error | PASS | `backend/test/npc-reply.test.ts` — `provider failures > hides the provider message` |
| Secrets live only in server environment variables | Example env file | PASS | `.env.example` lists `ANTHROPIC_API_KEY=` (empty), `NPC_MODEL`, `NPC_PROMPT_VERSION`, `ALLOWED_ORIGINS`, `MODEL_TIMEOUT_MS`; `backend/test/config.test.ts` — `config > uses safe defaults` |
| Secrets live only in server environment variables | Logs | PASS | `backend/test/logging.test.ts` — `request log > holds no API key, prompt text or request body on provider_error` |
| Only allowed origins | Allowed origin preflight | PASS (re-check after deploy) | `backend/test/npc-reply.test.ts` — `origins > answers an allowed preflight with CORS headers` |
| Only allowed origins | Other origin | PASS (re-check after deploy) | `backend/test/npc-reply.test.ts` — `origins > rejects a POST from another origin with no model call`, `rejects a preflight from another origin` |
| Only allowed origins | No origin | PASS (re-check after deploy) | `backend/test/npc-reply.test.ts` — `origins > rejects a POST with no Origin header with no model call` |
| Model output is bounded | One call per request | PASS | `backend/test/npc-reply.test.ts` — `bad model output > ... with one model call`; `backend/test/model-client.test.ts` — `AnthropicModelClient > does not retry a failed call`, `sends the token cap, no thinking, the schema and the configured model` (`MAX_OUTPUT_TOKENS` = 200) |
| Versioned prompt | Missing prompt version | PASS | `backend/test/config.test.ts` — `prompt loader > fails clearly for a missing version` |
| Prompt test set | Offline test run | PASS | `backend/test/prompt-cases.test.ts` — `prompt v1 test set` (23 tests: ≥8 cases, 5 attitudes + held/not-held/history/root-cause coverage, id resolution, required checks, config) |
| Prompt test set | Live prompt check | NOT COVERED | `npm run prompt-test` not executed because `backend/.env` is not present locally (`backend/scripts/prompt-test.ts` implements the check, awaiting live run with API key) |

## Bugs Found

None in offline tests or typechecks.

- **Pending live verification:**
  1. `Prompt test set > Live prompt check`: requires `backend/.env` with `ANTHROPIC_API_KEY` to execute `npm run prompt-test`.
  2. `Only allowed origins` (`Allowed origin preflight`, `Other origin`, `No origin`): verified in unit tests; re-check against the live Vercel HTTP endpoint after deploy.
