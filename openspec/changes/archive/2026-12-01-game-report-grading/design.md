# Design

## Context

- `AIClient` (Autoload) is transport only: `send_npc_reply(url, body, timeout)` → request
  id, `npc_reply_finished(id, result)` signal, `cancel(id)`, fake transport for tests. The
  dialogue panel owns ask state, pause and fallback.
- `GameState` holds `report: IncidentReport` (four trimmed sections or "none"),
  `revealed_fact_ids` (reveal order) and a `TruthSheet` (`root_cause_id`, `chain`,
  `red_herrings`, `fixes`, `prevention`). `ClueBoardState` holds pins in pin order.
- `Run` swaps screens: report form → `MeetingPlaceholder.show_choice(report)`.
- `backend-grade-report` (merged in PR #37, archived) defines the server contract and returns
  `{ ok, grade | error }`. The backend already makes one model call per request. Its
  revised design (PR #37) puts the case blame data from `case-blame-data` (#40) in the
  grader prompt, defines `blamed_wrong_person` from that data and `hid_known_facts` as
  "contradicted, or core information missing from both 事象 and 原因; brevity is not
  hiding", runs the grader at the lowest temperature, holds flag cases to 3/3 live passes,
  and is rate-limited by one Vercel Firewall rule (30 requests/minute/IP) shared with
  `/npc-reply`, because the Hobby plan allows only one rule.
- `NpcReplyResult.from_response` returns `http_<status>` before reading the body, so the
  backend's error code is lost on every non-200 reply (#36). This change touches the same
  mapping, so it fixes #36 here.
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
`http_<status>:<error>` (#36: a non-200 body is still read, and a known backend `error`
code is kept, e.g. `http_502:bad_model_output` vs `http_502:provider_error`), `bad_json`,
`bad_shape`. The parsing lives in one shared helper used by both `NpcReplyResult` and the
grade result, so NPC fallback logs gain the same detail. Retry when the code is
`network`, `timeout`, `bad_json`, `bad_shape` or the status part is ≥ 500; never for 4xx
(the same body will be rejected again; this also covers a 429 from the rate rule). Hard cap: 2 sends per run, counted in `ReportGrader`, independent of the
NPC budget (GDD §13: "+ 2 grader calls").

### D4. Keyword data and matching
`game/report/grade_keywords.json`:
```json
{
  "fallback_feedback": "The client could not read your report in detail today. This score comes from the key points it found.",
  "facts": { "fact_lit_ticket_calendar": { "en": ["calendar month", "OC-142"], "ja": ["暦月"], "vi": ["tháng dương lịch"] } },
  "fixes": { "lost_in_translation": [{ "en": ["closing period"], "ja": ["締め日"], "vi": ["kỳ chốt"] }, "..."] },
  "prevention": { "lost_in_translation": [{ "en": ["glossary"], "ja": ["用語集"], "vi": ["thuật ngữ"] }, "..."] }
}
```
Each entry is keyed by language so the loader can require a non-empty `vi` list. Lists are indexed like `fix_space.fixes` / `prevention` in the template. Matching:
`text.to_lower().contains(keyword.to_lower())` over the section text; Japanese keywords
(月次締め, はい) work as plain substrings. Every fact and item also has at least one
Vietnamese keyword (e.g. "kỳ chốt", "chưa xác nhận", "không tạo ticket"), because PR #37
D7 grades a non-English report on its content; without them a correct Vietnamese report
would score near 0 in the fallback and land in Escalation. `to_lower()` handles
Vietnamese capitals; keywords are written in NFC, and diacritic-free spellings ("ky
chot") are added for the main facts since players often type without accents. The font
gap for Vietnamese in the web build is #42, not this change. Keywords are balance data: edits are logged in
`playtest/tuning-log.md`, no change needed.

### D5. Ending flags: AI only (PO decision, option A)
| Source | stored `hid_known_facts` | stored `blamed_wrong_person` |
|---|---|---|
| `ai` | the grader's value | the grader's value |
| `keywords` | `false` | `false` |

- The keyword fallback is a degraded mode and never leads to a flag ending (Cover-up,
  Wrong Culprit), only to a score-based one. Keyword matching cannot tell brevity from
  hiding, nor mentioning from blaming.
- `code_hid = any(pinned ∩ chain ids, matching none of its keywords)` is still computed,
  stored as `code_hid_known_facts` and logged (`code_hid=`), so playtests can compare it
  with the grader and tune the keyword lists. It changes no stored flag.
- One omission, one penalty: in a keyword grade the omission lowers `honesty` only.
- *Previous rule* (stored flag = AI OR code check) is dropped: a short correct report
  using other words than the keyword list got Cover-up and the AI could not clear it.
  Injection resistance no longer needs it: PR #37's five injection cases expect
  `accuracy ≤ 1`, so an injected report lands in Escalation anyway.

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
- [Retrying `bad_model_output` at the lowest temperature often gives a similar answer] →
  accepted: the 2-request cap bounds the cost, and the keyword fallback follows.
- [A player who knows the fallback sets no flags could try to force it] → the game sends
  only valid requests, so a 4xx needs a modified client; that player only loses the AI
  feedback and gets a score-based ending. Accepted.

## Migration Plan

No save data. Shipping with `grade_url` empty keeps behavior offline-only; setting the URL
after the deploy gate turns on AI grading. Rollback: clear `grade_url`.
