# Notes — game-report-grading

## 2026-11-29 — Proposal

- Part 2 of issue #11; implement only after `backend-grade-report` is merged.
- PO decision: stored `hid_known_facts` = grader value OR code check (pinned chain fact not mentioned); retry once except on 4xx; keyword fallback from `game/report/grade_keywords.json`.
- `openspec validate --strict` passes; waiting for Harry's approval.

## 2026-11-30 — Revision after PR #38 review

- PO decision, option A: ending flags come only from the AI grade; a keyword grade sets both flags false. The code check stays as `code_hid_known_facts` in the grade and log, for tuning only.
- One omission, one penalty in the fallback (`honesty` only); Vietnamese keywords added so a correct Vietnamese report survives the fallback (PR #37 D7).
- Folded #36 in: non-200 replies keep the backend error code (`http_502:bad_model_output`) for NPC replies and grading; merged `main` (case-blame-data, revised PR #37 context).

### 2026-11-30 — main synced after PR #37
- Merged `main` with the archived `backend-grade-report`; the grade request and reply in `openspec/specs/ai-backend/spec.md` match this change's spec.
- Design context now names the real rate limit: one shared Vercel rule, 30 requests/minute/IP for both endpoints.
- Still waiting for an "Approved" comment on PR #38 before `/opsx:apply`.

### 2026-11-30 — implemented
- Grading flow built test-first: `GradeKeywords`, `GradeRequest`, `GradeReplyCheck`, `KeywordGrader`, `HiddenFactCheck`, `ReportGrader`, shared `AIResponse` (#36); 494 GUT tests pass.
- Keyword entries are keyed by language (`en`/`ja`/`vi`) so the loader enforces a Vietnamese keyword (design D4 updated).
- Web build checked with keywords only and against a local `vercel dev` backend: waiting line, then `[grade] source=ai attempts=1`; the only console errors come from an existing report-form focus bug (not this change).

### 2026-12-01 — report form focus error fixed (PO: fix in PR #38)
- A key press while a button had focus logged "Attempted to use 'has' ... into a TypedArray" from `report_form.gd`; the check now tests `focused is TextEdit` first.
- New GUT test `test_key_press_on_a_button_logs_no_error` asserts zero engine errors; it failed before the fix.
- Full suite: 59 scripts, 498 tests pass.

### 2026-12-01 — QA passed, archived
- Antigravity QA PASS on `c88e58e` (`playtest/qa-game-report-grading.md`): 34/34 scenarios, 498 GUT tests, web export clean.
- Synced specs: new `report-grading`; `incident-report` and `npc-ai-reply` requirements replaced. The `npc-ai-reply` fallback text was tightened (same rules) to stay under the 500-character strict limit.
- QA's non-blocking note (`ReportGrader._on_run_reset` keeps `_attempts`/`_body`) left as is: one grader per run, so it cannot trigger.
