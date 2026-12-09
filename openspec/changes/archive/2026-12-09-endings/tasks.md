# Tasks

## 1. Ending Thresholds, Copy Data, and Resolver (Test-First)

- [x] 1.1 Write failing unit tests in `game/tests/unit/test_ending_resolver.gd` covering all 5 endings in priority order (`no report -> escalation`, `hid_known_facts -> cover_up` even when `blamed_wrong_person = true`, `blamed_wrong_person -> wrong_culprit`, `accuracy <= 1 -> escalation`, `trust_restored` bar met, middle band -> `follow_up_required`), `[ending]` log formatting, and verifying every ending id has a non-empty `title` and `summary` in `game/run/ending/endings_data.json`.
- [x] 1.2 Create `EndingThresholds` (`game/run/ending/ending_thresholds.gd` and `ending_thresholds.tres`), `endings_data.json` + loader (`game/run/ending/endings_data.json`, `ending_copy.gd`), and `EndingResolver` (`game/run/ending/ending_resolver.gd`) so all tests in `test_ending_resolver.gd` pass.

## 2. Meeting Continue & Ending Screen (Test-First)

- [x] 2.1 Write failing integration tests in `game/tests/integration/test_endings.gd` covering: `Continue` disabled/hidden while grading is pending and enabled once graded or on no-report; `EndingScreen` showing title/summary, scores + feedback (and `Graded offline` for keyword grades), `Cover-up` + `blamed_wrong_person` extra wrong-blame line with `not_to_blame` NPCs, full hidden truth, missed chain facts vs. none missed, no-report Escalation without scores, and `New case` resetting `GameState` to `BriefingScreen`.
- [x] 2.2 Update `MeetingPlaceholder` (`game/run/meeting/meeting_placeholder.gd` and `.tscn`) to add `%ContinueButton` emitting `continue_pressed` and keep existing `test_run_flow.gd` and `test_run_grading.gd` passing.
- [x] 2.3 Create `EndingScreen` (`game/run/ending/ending_screen.gd` and `.tscn`) sized for the 640×360 viewport (scrollable body + pinned `%NewCaseButton` footer), and wire `MeetingPlaceholder.continue_pressed -> _show_ending` (logging `[ending] id=<ending> source=<ai|keywords|none>`) and `EndingScreen.new_case_pressed -> GameState.reset_run() + _show_briefing()` in `game/run/run.gd` so all tests in `test_endings.gd` pass.

## 3. Documentation & Full Verification

- [x] 3.1 Update `docs/gdd.md` §11 with the 5 endings (`Trust Restored`, `Follow-up Required`, `Wrong Culprit`, `Cover-up`, `Escalation`), their conditions, and the priority order (removing "draft").
- [x] 3.2 Run full GUT suite (`godot --headless --path game -s addons/gut/gut_cmdln.gd`) and headless Web export (`godot --headless --path game --export-release "Web" ../build/web/index.html`) and verify all tests pass with no export errors, including layout verification at 640×360 with longest-case content (600-char feedback and both flag lines).

## Workflow follow-up

- Antigravity implements and verifies locally, then opens/updates the PR for QA by Claude Code (read-only: run tests, web build, acceptance criteria) or Harry.
- Archive `endings` on `change/endings` after verification passes (`openspec archive endings`), then merge into `main`.
