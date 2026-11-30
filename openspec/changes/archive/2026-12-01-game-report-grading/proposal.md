# Proposal

Owner: Claude Code
Issue: #11 (part 2 of 2), also fixes #36
Depends on: `backend-grade-report` (implement after it is merged)

## Why

After `backend-grade-report`, the server can grade a report, but the game never asks and
has nothing to fall back on. GDD §10 says the game itself must not trust the grader: it
checks the JSON shape and ranges, retries once, and falls back to keyword scoring. The endings (#12) need a grade for
every run, AI or not.

## What Changes

- **Grade after Submit report.** When the player submits a report, the game sends one
  `POST /grade-report` request built from the Truth Sheet ids, the revealed and pinned
  clues and the four report sections. "Submit nothing" sends no request.
- **The game checks the reply itself:** HTTP 200, `ok: true`, exactly the seven grade
  fields, scores whole numbers 0–3, flags booleans, `feedback` 1–600 characters.
- **Retry once, then fall back.** A failed attempt (network error, timeout, 5xx, bad JSON,
  failed check) is retried once. A 4xx is not retried. After the second failure, or with
  no `grade_url` configured, the game scores the report by keywords. At most two grade
  requests per run.
- **Keyword scoring** from a new data file `game/report/grade_keywords.json`: keywords per
  chain fact and per fix and prevention item of each variant, plus the fixed fallback
  feedback line, in English, Japanese and Vietnamese (a non-English report is graded on
  its content, PR #37 D7). A test fails when any fact or fix of the template has no
  keywords or no Vietnamese keyword.
- **Ending flags come only from the AI grade (PO decision, option A).** With an AI grade,
  `blamed_wrong_person` and `hid_known_facts` are the grader's values. A keyword grade
  sets both to false, so the fallback never leads to Cover-up or Wrong Culprit; an
  omission costs `honesty` only. The code check of pinned facts is still computed, stored
  as `code_hid_known_facts` and logged, for tuning only.
- **Backend error codes are kept (#36).** A non-200 reply's body is still read, so logs
  show `http_502:bad_model_output` vs `http_502:provider_error`, for NPC replies and
  grading alike.
- **One grade per run** stored in `GameState` with its source (`ai` or `keywords`), cleared
  on a new run; a late reply after a reset is ignored.
- **Meeting screen waits for the grade.** It shows "Tanaka-san is reading your report…"
  until the grade is stored, then the existing line. The clock does not run.
- **Logs** hold one `[grade]` line with source, attempts, scores, flags and `code_hid`,
  never report text or feedback.
- **AI settings:** `grade_url` (empty until the deploy gate) and `grade_timeout_seconds`
  (default 25) in `game/ai/ai_config.tres`.

Out of scope:
- Endings, the ending screen and showing scores or feedback (#12).
- Any backend change.

## Capabilities

### New Capabilities

- `report-grading`: how the game gets a grade for the run's report: the request, the reply
  check, retry, keyword fallback, the code check of `hid_known_facts`, storage and logs.

### Modified Capabilities

- `incident-report`: the meeting screen after Submit report first shows a waiting line
  until the grade is ready.
- `npc-ai-reply`: a non-200 reply keeps the backend's error code in the fallback reason
  (`http_<status>:<error>`).

## Impact

- New: `game/report/grade_*.gd` (request builder, reply check, keyword scorer, grade
  result), `game/report/grade_keywords.json`, GUT tests under `game/tests/`.
- Changed: `game/ai/ai_client.gd` (send a grade request, same transport),
  `game/ai/npc_reply_result.gd` (#36, shared response parsing),
  `game/ai/ai_config.gd` + `.tres`, `game/game_state.gd` (grade storage),
  `game/run/run.gd`, `game/run/meeting/meeting_placeholder.*`, `docs/gdd.md` §10 (flags from the AI only;
drop "`hid_known_facts` is also checked by code").
- Backend: no changes (`grade_keywords.json` is game-only and not synced).
- No new Autoload, no project settings or export preset change.
