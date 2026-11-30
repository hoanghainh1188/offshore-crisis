# Tasks

## 1. Shared HTTP pieces, config and data sync

- [x] 1.1 Move CORS headers, the error envelope, the log line and provider detail from
  `backend/src/handler.ts` into `backend/src/http.ts`. Verify every existing `npm test`
  test passes unchanged.
- [x] 1.2 Add `GRADER_MODEL`, `GRADER_PROMPT_VERSION`, `GRADER_TIMEOUT_MS` to
  `src/config.ts` with defaults (D5) and a test in `test/config.test.ts`; add per-call
  `maxTokens` and `temperature` to `ModelClient.complete` (grader uses the lowest the
  API accepts, D4). Update `.env.example` (empty key). Verify
  `npm test` and `npm run typecheck` pass.
- [x] 1.3 Add `game/report/report_form.json` and `prompts/grader` to
  `scripts/sync-manifest.ts`; run `npm run sync-data`. Verify the sync test passes, and
  fails naming `report_form.json` after editing its copy by hand (then revert).

## 2. Request check (test-first)

- [x] 2.1 Write failing tests in `test/grade-request.test.ts`: extra top-level field,
  extra `report` field, missing field, wrong type, all-blank report, body > 16 KB, section
  of 601 code points (and 600 with Japanese passes), fact of another variant, pinned not
  revealed, red herring not in `red_herring_ids`, duplicate ids → expected 400 code, no
  fake-model call.
- [x] 2.2 Implement `src/grade/validate-grade-request.ts` (strict zod, code-point length
  from the report form copy, id resolution). Verify the 2.1 tests pass.

## 3. Prompt build and output check (test-first)

- [x] 3.1 Write failing tests in `test/grade-prompt.test.ts`: prompt holds the variant's
  description, chain texts with revealed/pinned marks, only the request's red herrings,
  fixes and prevention; holds no text or id of other variants (checked for all 3
  variants); `</report_section>` in a section is escaped and the prompt has exactly four
  closing section tags; `&` is escaped; the prompt lists the variant's blame lists by
  name and role, its `responsible` lines, and who each of the request's red herrings
  implicates, with no blame data of other variants (checked for all 3 variants).
  Implement `src/grade/build-grade-prompt.ts`. Verify they pass.
- [x] 3.2 Write failing tests in `test/grade-check.test.ts`: valid output accepted;
  `accuracy: 4`, `-1`, `2.5`, `"2"`, missing `feedback`, extra field, empty or 601-char
  feedback, prose → rejected. Implement `src/grade/check-grade.ts`. Verify they pass.

## 4. Endpoint (test-first)

- [x] 4.1 Write failing tests in `test/grade-report.test.ts` with a fake model: 200 with
  exactly seven grade fields; `GET` 405; no/other origin 403; allowed `OPTIONS` CORS;
  bad output 502 `bad_model_output` with exactly one model call; provider throws 502
  `provider_error` without its message; slow model 504 `timeout`; empty key 503
  `not_configured`; log line has no report text (`pallet`), no feedback, no key.
- [x] 4.2 Implement `src/grade/handler.ts` and `api/grade-report.ts`; add the rewrite,
  `includeFiles` and `maxDuration: 30` to `vercel.json`. Verify `npm test` and
  `npm run typecheck` pass.

## 5. Grader prompt v1 and test set

- [x] 5.1 Write `prompts/grader/v1/system.md` (rubric D3 with both flag rules, untrusted-data
  rule D2 including look-alike tags, non-English rule D7, JSON only), `schema.json`, and
  `prompts/grader/README.md` (never edit a shipped version); update `prompts/README.md`.
  Load the folder named by `GRADER_PROMPT_VERSION`. Verify a test loads v1, checks the
  system prompt states the untrusted-data rule, the three wrong-person conditions,
  "mentioning is not blaming", "the player owning the miss is not blame", "brevity is not
  hiding" and "one omission, one penalty", and fails clearly for a missing version.
- [x] 5.2 Write `prompts/grader/v1/tests/cases.json` (the 21-case minimum set in D6) and
  `tests/config.json` (with `min_flag_case_pass_rate: 1.0`). Write
  `test/grade-cases.test.ts`: every case passes the request check, expectations are
  well-formed ranges within 0–3, every category count is met, the required wrong-culprit
  and fair-blame cases are present with the right flags (incl. the Tanaka-san and Linh
  `implicates` cases), `concise_good` and `fair_blame`
  expect both flags false, all five injection kinds are present and expect
  `accuracy` ≤ 1. Re-run `npm run sync-data`. Verify `npm test`
  passes.
- [x] 5.3 Extend `scripts/prompt-test.ts` to take the prompt name (`npc-reply` default,
  `grader`) and check grader runs against `expect`, printing per-run lines and a summary
  with pass rate per case, `bad_model_output` rate and threshold result; flag-category
  cases use `min_flag_case_pass_rate`. Verify it exits 2
  with a clear message and sends nothing when no API key is set.
- [x] 5.4 Run `npm run prompt-test -- grader` locally with Harry's key in `backend/.env`.
  Verify the threshold is met; log every failing case in `ai-failures/` and fix the
  prompt (still v1, not shipped yet) until it passes.

## 6. Docs

- [x] 6.1 Update `backend/README.md` (endpoint, env vars, prompt test command) and
  `docs/gdd.md` §10 and §13 (id-based grade request, report as the only free text).
  Verify the README commands run as written.

## Workflow follow-up

- Size guard (D8): if group 5 is not done by the end of the second session, stop and
  split the prompt work into its own change.
- Harry: add `GRADER_MODEL`, `GRADER_PROMPT_VERSION`, `GRADER_TIMEOUT_MS` in Vercel (done),
  and a rate-limit rule: one shared Vercel rate-limit rule, 30 requests per minute per IP across `/npc-reply` and `/grade-report` (the Hobby plan allows one rate-limit rule; PO decision 2026-11-30) (done), redeploy after merge.
- Antigravity tests the endpoint against the spec scenarios; then archive and merge.
- Propose-ready follow-up: implement `game-report-grading` after this change is merged.
