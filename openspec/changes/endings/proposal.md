# Proposal

## Why

The run currently stops at a `MeetingPlaceholder` screen that shows `"You handed in your report."` or `"You went into the meeting with no report."` with no outcome, no reveal of the hidden truth, and no way to start a new case (GDD §4, §11; issue #12). Completing the endings loop lets players see which of the 4 outcomes they earned, what actually happened, what they missed, and replay with a new seed.

## What Changes

- Add an ending resolver that decides one of 4 endings (**Trust Restored**, **Wrong Culprit**, **Cover-up**, **Escalation**) from the run's report choice and `GradeResult` using thresholds stored in a data file.
- Add a Continue button to the meeting screen once grading finishes (or immediately after "Submit nothing") to open the ending screen.
- Add an ending and reveal screen showing: the ending title and outcome summary, the score breakdown (when graded), the grader's feedback, the full hidden truth (root cause, chain facts with who held them, fixes, prevention, and process gaps), what chain facts the player missed, and a **New case** button that resets the run and returns to the briefing screen.

## Capabilities

### New Capabilities

- `endings`: Decides one of the 4 endings from the report and grade using data-driven thresholds, and presents the ending and hidden-truth reveal screen with a New case action.

### Modified Capabilities

- `incident-report`: Update "Screen after the report choice" so the meeting screen lets the player proceed to the ending screen once grading finishes (or at once after submitting nothing), instead of remaining a dead-end placeholder.

## Impact

- New ending logic, threshold data resource, and ending screen under `game/run/ending/`
- `game/run/meeting/meeting_placeholder.gd` and `.tscn` (add Continue button after grading / no-report)
- `game/run/run.gd` (transition from meeting to ending screen and handle New case reset to briefing)
- Unit and integration tests under `game/tests/unit/` and `game/tests/integration/`
