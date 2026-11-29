# Design

## Context

- `AIClient` (Autoload) is transport only: `send_npc_reply(url, body, timeout)` → request
  id, `npc_reply_finished(id, result)` signal, `cancel(id)`, fake transport for tests. The
  dialogue panel owns ask state, pause and fallback.
- `GameState` holds `report: IncidentReport` (four trimmed sections or "none"),
  `revealed_fact_ids` (reveal order) and a `TruthSheet` (`root_cause_id`, `chain`,
  `red_herrings`, `fixes`, `prevention`). `ClueBoardState` holds pins in pin order.
- `Run` swaps screens: report form → `MeetingPlaceholder.show_choice(report)`.
- `backend-grade-report` defines the server contract and returns
  `{ ok, grade | error }`. The backend already makes one model call per request.
- Allowed Autoloads: `GameState`, `EventBus`, `AIClient` only.

## Goals / Non-Goals

**Goals:** every submitted report ends with exactly one stored grade within at most two
requests; nothing from the network is trusted without the game's own check; all logic
testable in GUT with a fake transport.

**Non-Goals:** mapping grades to endings, showing feedback (#12); tuning keyword lists
beyond a first pass (playtest, `playtest/tuning-log.md`).

## Decisions

### D1. Who owns what
- `AIClient` gets `send_grade_report(url, body, timeout)` and `grade_report_finished(id,
  result)`, reusing the transport, timeout and cancel code. Still no game logic inside.
- New `ReportGrader` node (child of `Run`, not an Autoload) owns one grading: builds the
  request, sends, checks, retries, falls back, stores the grade in `GameState`, emits
  `grade_ready`. `Run` connects it to the meeting screen by signal.
- Pure helpers (static, unit-tested): `GradeRequest.build(state, board, report)`,
  `GradeReplyCheck.check(result) -> GradeResult|null`, `KeywordGrader.score(...)`,
  `HiddenFactCheck.check(...)`.
- Alternative: put grading in `GameState`. Rejected: keeps network flow out of the state
  Autoload, as `game-ai-client` did for NPC asks.

### D2. Reply check in GDScript
JSON numbers parse as `float`. A score passes when `typeof == TYPE_FLOAT or TYPE_INT`,
`value == floor(value)` and `0 <= value <= 3`; stored as `int`. Flags must be `TYPE_BOOL`.
`grade` keys must equal the seven names exactly (sorted compare). `feedback` length is
checked on the stripped string (1–600).

### D3. Retry rule
Failure codes reuse `NpcReplyResult` style: `network`, `timeout`, `http_<status>`,
`bad_json`, `bad_shape`, `server_<code>`. Retry when the code is `network`, `timeout`,
`bad_json`, `bad_shape` or the status is ≥ 500; never for 4xx (the same body will be
rejected again). Hard cap: 2 sends per run, counted in `ReportGrader`, independent of the
NPC budget (GDD §13: "+ 2 grader calls").

### D4. Keyword data and matching
`game/report/grade_keywords.json`:
```json
{
  "fallback_feedback": "The client could not read your report in detail today. This score comes from the key points it found.",
  "facts": { "fact_lit_ticket_calendar": ["calendar month", "OC-142"], "...": [] },
  "fixes": { "lost_in_translation": [["closing period", "20th"], ["re-run acceptance", "accounting"]] },
  "prevention": { "lost_in_translation": [["glossary"], ["to confirm", "block"]] }
}
```
Lists are indexed like `fix_space.fixes` / `prevention` in the template. Matching:
`text.to_lower().contains(keyword.to_lower())` over the section text; Japanese keywords
(月次締め, はい) work as plain substrings. Keywords are balance data: edits are logged in
`playtest/tuning-log.md`, no change needed.

### D5. hid_known_facts
`code_hid = any(pinned ∩ chain ids, not mentioned in any section)`. Stored grade holds
`hid_known_facts = ai_hid or code_hid`, plus `ai_hid_known_facts` (null for keywords) and
`code_hid_known_facts`. For a keyword grade, `hid_known_facts = code_hid`.
- Why OR: an injected report can make the grader say false; code cannot be talked out of
  it. The grader can still flag softening that keyword matching misses (Harry's decision).
- Trade-off: a player who explains a pinned fact in words with no keyword is flagged.
  Mitigated by generous keyword lists; tuned in playtests.

### D6. Run reset and late replies
`ReportGrader` keeps the current request id and a run token from `GameState`. On reset it
calls `AIClient.cancel(id)` and frees itself; any late result whose id is not current is
dropped before the retry decision, so no second send happens.

### D7. Settings
`AIConfig` gets `grade_url: String = ""` and `grade_timeout_seconds: float = 25.0`
(above the backend's 20 s grader timeout). `grade_url` stays empty until the deploy gate,
so `main` uses keyword scoring until then.

## Risks / Trade-offs

- [Up to ~50 s wait in the worst case (2 × 25 s)] → waiting line, no clock, rare; tuned
  later.
- [Keyword scoring is crude] → only a fallback; endings for keyword grades are still
  reachable; noted in feedback line.
- [Client can lie about its own run] → accepted; no leaderboard.

## Migration Plan

No save data. Shipping with `grade_url` empty keeps behavior offline-only; setting the URL
after the deploy gate turns on AI grading. Rollback: clear `grade_url`.
