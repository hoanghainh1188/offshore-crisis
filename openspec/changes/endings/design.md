# Design

## Context

See `proposal.md` for motivation. Currently `Run` (`game/run/run.gd`) swaps between `BriefingScreen`, `OfficeRoom`, `ReportForm`, and `MeetingPlaceholder`. Existing integration tests (`test_run_flow.gd`, `test_run_grading.gd`) assert that `MeetingPlaceholder` displays `"Tanaka-san is reading your report…"`, `"You handed in your report."`, and `"You went into the meeting with no report."` with `%TimeLabel = "17:00"`.

## Goals / Non-Goals

**Goals:**
- Keep `MeetingPlaceholder` intact with its `%TimeLabel` and `%MessageLabel` so all existing `run-flow` and `report-grading` assertions continue to pass, adding a `%ContinueButton` that transitions to `EndingScreen`.
- Isolate ending resolution in a pure `EndingResolver` class and `EndingThresholds` Resource (`ending_thresholds.tres`) so thresholds can be tuned without touching code and tested deterministically in GUT.
- Present all required reveal sections clearly on `EndingScreen` inside a scrollable container so nothing clips at the 1280×720 viewport.

**Non-Goals:**
- Persistent cross-run history or leaderboard (not in MVP scope).
- Changing how `ReportGrader` scores reports or sets flags.

## Decisions

1. **Pure `EndingResolver` + `EndingThresholds` Resource**
   - `EndingThresholds` (`Resource` saved at `game/run/ending/ending_thresholds.tres`) holds:
     - `trust_min_accuracy: int = 2`
     - `trust_min_honesty: int = 3`
     - `trust_min_solution_sum: int = 4`
     - `escalation_max_accuracy: int = 1`
   - `EndingResolver.resolve(report: IncidentReport, grade: GradeResult, thresholds: EndingThresholds) -> StringName` returns one of `&"trust_restored"`, `&"wrong_culprit"`, `&"cover_up"`, `&"escalation"` in priority order:
     1. `report == null or not report.submitted or grade == null` → `&"escalation"`
     2. `grade.hid_known_facts` → `&"cover_up"`
     3. `grade.blamed_wrong_person` → `&"wrong_culprit"`
     4. `grade.accuracy <= thresholds.escalation_max_accuracy` → `&"escalation"`
     5. `grade.accuracy >= thresholds.trust_min_accuracy and grade.honesty >= thresholds.trust_min_honesty and (grade.fix_quality + grade.prevention_quality) >= thresholds.trust_min_solution_sum` → `&"trust_restored"`
     6. Otherwise → `&"escalation"`
   - *Alternative considered*: Putting thresholds in JSON. A `.tres` `Resource` matches `RunTuning`, `DialogueTuning`, and `AIConfig` already used in this repo.

2. **Meeting → Ending transition**
   - `MeetingPlaceholder` adds `%ContinueButton` (hidden/disabled while `grade_pending == true`, visible and enabled once graded or for no-report) and emits `continue_pressed`.
   - `Run._show_meeting` connects `meeting.continue_pressed` to `_show_ending`, which frees `grader` (if any) and swaps to `EndingScreen`.

3. **New case reset**
   - `EndingScreen` emits `new_case_pressed` when `%NewCaseButton` is pressed.
   - `Run._on_new_case_pressed` calls `GameState.reset_run()`, clears `grader`, and calls `_show_briefing()` (re-using the same `_ready()` briefing setup).

## Risks / Trade-offs

- [Long hidden-truth text on 1280×720] → Wrap the `EndingScreen` content in a `ScrollContainer` with `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` on all labels, keeping `%NewCaseButton` pinned in a footer outside the scroll area so it is always reachable.
