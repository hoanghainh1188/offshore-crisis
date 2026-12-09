# Proposal

Owner: Antigravity (assigned by Harry)

## Why

The run currently stops at a `MeetingPlaceholder` screen that shows `"You handed in your report."` or `"You went into the meeting with no report."` with no outcome, no reveal of the hidden truth, and no way to start a new case (GDD §4, §11; issue #12). Completing the endings loop lets players see which of the 5 outcomes they earned, what actually happened, what they missed, and replay with a new seed.

## What Changes

- Add an ending resolver that decides one of 5 endings (**Trust Restored**, **Follow-up Required**, **Wrong Culprit**, **Cover-up**, **Escalation**) from the run's report choice and `GradeResult` using thresholds stored in a data file (`EndingThresholds.tres`) and titles/summaries stored in a data file (`endings_data.json`).
- Add a Continue button to the meeting screen once grading finishes (or immediately after "Submit nothing") to open the ending screen.
- Add an ending and reveal screen (verified at the 640×360 game viewport) showing: the ending title and summary, the score breakdown (or no-report line, plus an offline-graded indicator when scored by keywords), the grader's feedback, an extra wrong-blame note when `Cover-up` is triggered alongside `blamed_wrong_person`, who was not to blame (`not_to_blame` / `not_sole_blame`) on blame endings, the full hidden truth (root cause, chain facts with who held them, fixes, prevention, and process gaps), what chain facts the player missed, and a **New case** button that resets the run and returns to the briefing screen.
- Log `[ending] id=<ending> source=<ai|keywords|none>` (no report text) when the ending is decided.
- Update `docs/gdd.md` §11 with the 5 endings, their conditions, and the priority order.

## Capabilities

### New Capabilities

- `endings`: Decides one of the 5 endings from the report and grade using data-driven thresholds and copy, logs the ending, and presents the ending and hidden-truth reveal screen with a New case action.

### Modified Capabilities

- `incident-report`: Update "Screen after the report choice" so the meeting screen lets the player proceed to the ending screen once grading finishes (or at once after submitting nothing), instead of remaining a dead-end placeholder.

## Impact

- New ending logic, threshold `.tres`, copy `.json`, and ending screen under `game/run/ending/`
- `game/run/meeting/meeting_placeholder.gd` and `.tscn` (add Continue button after grading / no-report)
- `game/run/run.gd` (transition from meeting to ending screen and handle New case reset to briefing)
- `docs/gdd.md` (§11 Endings)
- Unit and integration tests under `game/tests/unit/` and `game/tests/integration/`
