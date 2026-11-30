# Tasks

Start only after `backend-grade-report` is merged into `main`.

## 1. Data and pure helpers (test-first)

- [x] 1.1 Write `game/report/grade_keywords.json` (D4) for all three variants, with
  English, Japanese and Vietnamese keywords (plus diacritic-free spellings for the main
  facts). Write a failing GUT test that every chain fact, fix and prevention item of every
  variant in `game/case/templates/wrong_delivery.json` has at least one keyword and at
  least one Vietnamese keyword, and the file has a non-empty `fallback_feedback`; make it pass with a small loader. Verify with the headless
  GUT command.
- [x] 1.2 Write failing GUT tests for `GradeRequest.build`: exact six fields, run's
  variant and red herrings, revealed in reveal order, pinned in pin order, trimmed
  sections, no attitudes/knowledge/text. Implement it. Verify GUT passes.
- [x] 1.3 Write failing GUT tests for `GradeReplyCheck`: valid reply → `GradeResult`
  with int scores; `accuracy: 5`, `-1`, `1.5`, `"2"`, string flag, empty or 601-char
  feedback, extra or missing field, `ok: false`, non-JSON → failure with the right code.
  Implement it. Verify GUT passes.
- [x] 1.4 Write failing GUT tests for `KeywordGrader` and `HiddenFactCheck` covering every
  scenario in the `report-grading` spec (good report, empty 対策, omission costs honesty
  only with both flags false, Vietnamese report, case-insensitive and Japanese match,
  code check true for a left-out pinned fact and false for a pinned red herring).
  Implement them. Verify GUT passes.
- [x] 1.5 (#36) Write failing GUT tests in `test_npc_reply_result.gd` with real backend
  bodies: 503 `not_configured` → `http_503:not_configured`; 502 `bad_model_output` and
  `provider_error` told apart; 504 non-JSON and unknown code → `http_504`. Move the
  response parsing into one helper used by `NpcReplyResult` and the grade result.
  Update `test_dialogue_ai.gd` expectations. Verify GUT passes.

## 2. Transport and settings

- [x] 2.1 Add `grade_url` and `grade_timeout_seconds` to `AIConfig` and
  `ai_config.tres` (empty URL, 25 s). Add `send_grade_report` and
  `grade_report_finished` to `AIClient`, reusing transport, timeout and cancel. Extend the
  AIClient GUT test with a fake transport: result arrives by signal, timeout gives
  `timeout`, cancel drops the result. Verify GUT passes.

## 3. Grading flow (test-first)

- [x] 3.1 Write failing GUT tests for `ReportGrader` with a fake transport: one send on
  submit; no send with empty `grade_url` (keyword grade at once); bad-then-good → 2 sends,
  source `ai`; two timeouts → 2 sends, source `keywords`; HTTP 400 → 1 send, keywords;
  never a third send; `http_502:bad_model_output` is retried; reset while pending → no
  grade, no retry, late reply ignored; AI flags are stored as returned; a keyword grade
  stores both flags false and `code_hid_known_facts` from the code check; log lines match
  the spec (`code_hid=`, `reason=http_502:bad_model_output`) and never contain report text
  (`pallet`) or feedback.
- [x] 3.2 Implement `ReportGrader` and `GameState.grade` (cleared on new run). Verify the
  3.1 tests and the full GUT suite pass.

## 4. Meeting screen

- [x] 4.1 Write failing GUT integration tests: after Submit report the meeting screen
  shows `17:00` and "Tanaka-san is reading your report…" while pending, then "You handed
  in your report." on `grade_ready`; Submit nothing shows its line at once and sends no
  request; the clock does not move. Wire `Run` → `ReportGrader` → `MeetingPlaceholder`
  by signals. Verify GUT passes.
- [ ] 4.2 Export the web build and play one run to the meeting with `grade_url` empty and
  once pointed at a local backend (`npx vercel dev` in `backend/`, origin
  `http://localhost:8060` allowed). Verify no errors
  in the console and the `[grade]` log line appears.

## 5. Docs

- [ ] 5.1 Update `docs/gdd.md` §10 (retry rule, keyword scoring, flags only from the AI
  grade; replace "`hid_known_facts` is also checked by code" with the tuning-only code
  check) and add the keyword file to `playtest/tuning-log.md` notes. Verify the GDD
  matches the `report-grading` spec.

## Workflow follow-up

- Antigravity tests the web build against the `report-grading` and `incident-report`
  scenarios; then archive, merge, and close #11 and #36.
- Harry sets `grade_url` after the deploy gate.
