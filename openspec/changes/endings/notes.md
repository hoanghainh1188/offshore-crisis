# Notes — endings

## 2026-12-09 — Proposal & PO Review

- Initial proposal drafted by Antigravity for #12 (`4 endings and the reveal screen`).
- PR #57 review by Harry / Claude Code refined the design:
  - Added a 5th ending, **Follow-up Required**, for the middle band (`accuracy >= 2`, no flags, Trust Restored bar not met) so partial reports don't land in `Escalation`.
  - Fixed priority order: no report -> `Escalation` > `hid_known_facts` -> `Cover-up` > `blamed_wrong_person` -> `Wrong Culprit` > `accuracy <= 1` -> `Escalation` > `Trust Restored` bar -> `Trust Restored` > `Follow-up Required`.
  - When both `hid_known_facts` and `blamed_wrong_person` are set, `Cover-up` wins and the screen also notes the wrong blame and lists `not_to_blame` / `not_sole_blame` NPCs.
  - Ending titles and summaries live in `game/run/ending/endings_data.json` (not hardcoded).
  - Viewport is **640×360** (`project.godot`), so `EndingScreen` must be tested at 640×360 with longest-case content.
  - Added `[ending] id=<ending> source=<ai|keywords|none>` log line and `Graded offline` indicator for keyword-graded runs.

## 2026-12-09 — Implementation & PR #58 Review Fixes

- Implemented `EndingThresholds`, `EndingCopy`, `EndingResolver`, `EndingScreen`, `MeetingPlaceholder` Continue button, and `Run` flow (`bf31d51`).
- Updated `docs/gdd.md` §11 with the 5 endings and 6-step priority order.
- Addressed PR #58 review feedback: removed developer `root_cause_id` from `_format_truth`, updated `follow_up_required.summary` (logged in `playtest/tuning-log.md`), added `"also"` to the Cover-up wrong-blame note, and added an integration test for `Wrong Culprit` blame notes.
