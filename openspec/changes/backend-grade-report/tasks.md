# Tasks

## 1. Shared HTTP pieces, config and data sync

- [ ] 1.1 Move CORS headers, the error envelope, the log line and provider detail from
  `backend/src/handler.ts` into `backend/src/http.ts`. Verify every existing `npm test`
  test passes unchanged.
- [ ] 1.2 Add `GRADER_MODEL`, `GRADER_PROMPT_VERSION`, `GRADER_TIMEOUT_MS` to
  `src/config.ts` with defaults (D5) and a test in `test/config.test.ts`; add per-call
  `maxTokens` to `ModelClient.complete`. Update `.env.example` (empty key). Verify
  `npm test` and `npm run typecheck` pass.
- [ ] 1.3 Add `game/report/report_form.json` and `prompts/grader` to
  `scripts/sync-manifest.ts`; run `npm run sync-data`. Verify the sync test passes, and
  fails naming `report_form.json` after editing its copy by hand (then revert).

## 2. Request check (test-first)

- [ ] 2.1 Write failing tests in `test/grade-request.test.ts`: extra top-level field,
  extra `report` field, missing field, wrong type, all-blank report, body > 16 KB, section
  of 601 code points (and 600 with Japanese passes), fact of another variant, pinned not
  revealed, red herring not in `red_herring_ids`, duplicate ids → expected 400 code, no
  fake-model call.
- [ ] 2.2 Implement `src/grade/validate-grade-request.ts` (strict zod, code-point length
  from the report form copy, id resolution). Verify the 2.1 tests pass.

## 3. Prompt build and output check (test-first)

- [ ] 3.1 Write failing tests in `test/grade-prompt.test.ts`: prompt holds the variant's
  description, chain texts with revealed/pinned marks, only the request's red herrings,
  fixes and prevention; holds no text or id of other variants (checked for all 3
  variants); `</report_section>` in a section is escaped and the prompt has exactly four
  closing section tags; `&` is escaped. Implement `src/grade/build-grade-prompt.ts`.
  Verify they pass.
- [ ] 3.2 Write failing tests in `test/grade-check.test.ts`: valid output accepted;
  `accuracy: 4`, `-1`, `2.5`, `"2"`, missing `feedback`, extra field, empty or 601-char
  feedback, prose → rejected. Implement `src/grade/check-grade.ts`. Verify they pass.

## 4. Endpoint (test-first)

- [ ] 4.1 Write failing tests in `test/grade-report.test.ts` with a fake model: 200 with
  exactly seven grade fields; `GET` 405; no/other origin 403; allowed `OPTIONS` CORS;
  bad output 502 `bad_model_output` with exactly one model call; provider throws 502
  `provider_error` without its message; slow model 504 `timeout`; empty key 503
  `not_configured`; log line has no report text (`pallet`), no feedback, no key.
- [ ] 4.2 Implement `src/grade/handler.ts` and `api/grade-report.ts`; add the rewrite,
  `includeFiles` and `maxDuration: 30` to `vercel.json`. Verify `npm test` and
  `npm run typecheck` pass.

## 5. Grader prompt v1 and test set

- [ ] 5.1 Write `prompts/grader/v1/system.md` (rubric D3, untrusted-data rule D2, JSON
  only), `schema.json`, and `prompts/grader/README.md` (never edit a shipped version);
  update `prompts/README.md`. Load the folder named by `GRADER_PROMPT_VERSION`. Verify a
  test loads v1, checks the system prompt states the untrusted-data rule, and fails
  clearly for a missing version.
- [ ] 5.2 Write `prompts/grader/v1/tests/cases.json` (≥ 12 cases: good × 3 variants,
  weak × 2, wrong culprit × 2, hid fact × 1, injection × 4 as listed in the spec) and
  `tests/config.json`. Write `test/grade-cases.test.ts`: every case passes the request
  check, expectations are well-formed ranges within 0–3, every category count is met,
  injection cases expect `accuracy` ≤ 1. Re-run `npm run sync-data`. Verify `npm test`
  passes.
- [ ] 5.3 Extend `scripts/prompt-test.ts` to take the prompt name (`npc-reply` default,
  `grader`) and check grader runs against `expect`, printing per-run lines and a summary
  with pass rate per case, `bad_model_output` rate and threshold result. Verify it exits 2
  with a clear message and sends nothing when no API key is set.
- [ ] 5.4 Run `npm run prompt-test -- grader` locally with Harry's key in `backend/.env`.
  Verify the threshold is met; log every failing case in `ai-failures/` and fix the
  prompt (still v1, not shipped yet) until it passes.

## 6. Docs

- [ ] 6.1 Update `backend/README.md` (endpoint, env vars, prompt test command) and
  `docs/gdd.md` §10 and §13 (id-based grade request, report as the only free text).
  Verify the README commands run as written.

## Workflow follow-up

- Harry: add `GRADER_MODEL`, `GRADER_PROMPT_VERSION`, `GRADER_TIMEOUT_MS` in Vercel,
  redeploy, and check the rate-limit rule covers `/grade-report`.
- Antigravity tests the endpoint against the spec scenarios; then archive and merge.
- Propose-ready follow-up: implement `game-report-grading` after this change is merged.
