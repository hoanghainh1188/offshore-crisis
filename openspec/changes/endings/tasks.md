# Tasks

## 1. Ending Thresholds and Resolver

- [ ] 1.1 Create `EndingThresholds` Resource (`game/run/ending/ending_thresholds.gd` and `game/run/ending/ending_thresholds.tres`) with `trust_min_accuracy = 2`, `trust_min_honesty = 3`, `trust_min_solution_sum = 4`, and `escalation_max_accuracy = 1`.
- [ ] 1.2 Create `EndingResolver` (`game/run/ending/ending_resolver.gd`) implementing the 4 endings (`trust_restored`, `wrong_culprit`, `cover_up`, `escalation`) and display titles/summaries, and verify every branch and priority order with GUT unit tests in `game/tests/unit/test_ending_resolver.gd`.

## 2. Meeting Continue & Ending Screen

- [ ] 2.1 Update `MeetingPlaceholder` (`game/run/meeting/meeting_placeholder.gd` and `.tscn`) to add `%ContinueButton` (disabled/hidden while grading is pending, enabled when graded or on no-report) emitting `continue_pressed`.
- [ ] 2.2 Create `EndingScreen` (`game/run/ending/ending_screen.gd` and `.tscn`) displaying the ending title/summary, score breakdown (or no-report message), grader feedback, full hidden truth (root cause, chain facts with holders, fixes, prevention, responsible process gaps), missed chain facts, and `%NewCaseButton` emitting `new_case_pressed`.

## 3. Run Flow Integration & Verification

- [ ] 3.1 Wire `MeetingPlaceholder.continue_pressed -> _show_ending` and `EndingScreen.new_case_pressed -> GameState.reset_run() + _show_briefing()` in `game/run/run.gd`, and add integration tests in `game/tests/integration/test_endings.gd` covering graded ending, no-report Escalation, missed facts, and New case reset.
- [ ] 3.2 Run full GUT suite (`godot --headless --path game -s addons/gut/gut_cmdln.gd`) and headless Web export (`godot --headless --path game --export-release "Web" ../build/web/index.html`) and verify all tests pass with no export errors.
