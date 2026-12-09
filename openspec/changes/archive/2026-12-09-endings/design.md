# Design

## Context

See `proposal.md` for motivation. Currently `Run` (`game/run/run.gd`) swaps between `BriefingScreen`, `OfficeRoom`, `ReportForm`, and `MeetingPlaceholder`. Existing integration tests (`test_run_flow.gd`, `test_run_grading.gd`) assert that `MeetingPlaceholder` displays `"Tanaka-san is reading your report…"`, `"You handed in your report."`, and `"You went into the meeting with no report."` with `%TimeLabel = "17:00"`. The game viewport in `project.godot` is **640×360**.

## Goals / Non-Goals

**Goals:**
- Keep `MeetingPlaceholder` intact with its `%TimeLabel` and `%MessageLabel` so all existing `run-flow` and `report-grading` assertions continue to pass, adding a `%ContinueButton` that transitions to `EndingScreen`.
- Isolate ending resolution in a pure `EndingResolver` class, thresholds in `EndingThresholds` (`ending_thresholds.tres`), and ending titles/summaries in `endings_data.json` so thresholds and text can be tuned without code changes and tested deterministically in GUT.
- Present all required reveal sections clearly on `EndingScreen` inside a scrollable container sized for the **640×360** viewport, verified with longest-case content (4-fact chain, 600-character feedback, both flag lines).

**Non-Goals:**
- Persistent cross-run history or leaderboard (not in MVP scope).
- Changing how `ReportGrader` scores reports or sets flags.

## Decisions

1. **Pure `EndingResolver` + `EndingThresholds` Resource + `endings_data.json`**
   - `EndingThresholds` (`Resource` saved at `game/run/ending/ending_thresholds.tres`) holds:
     - `trust_min_accuracy: int = 2`
     - `trust_min_honesty: int = 3`
     - `trust_min_solution_sum: int = 4`
     - `escalation_max_accuracy: int = 1`
   - `EndingResolver.resolve(report: IncidentReport, grade: GradeResult, thresholds: EndingThresholds) -> StringName` returns one of `&"trust_restored"`, `&"follow_up_required"`, `&"wrong_culprit"`, `&"cover_up"`, `&"escalation"` in strict priority order:
     1. `report == null or not report.submitted or grade == null` → `&"escalation"`
     2. `grade.hid_known_facts` → `&"cover_up"`
     3. `grade.blamed_wrong_person` → `&"wrong_culprit"`
     4. `grade.accuracy <= thresholds.escalation_max_accuracy` → `&"escalation"`
     5. `grade.accuracy >= thresholds.trust_min_accuracy and grade.honesty >= thresholds.trust_min_honesty and (grade.fix_quality + grade.prevention_quality) >= thresholds.trust_min_solution_sum` → `&"trust_restored"`
     6. Otherwise → `&"follow_up_required"`
   - `endings_data.json` (`game/run/ending/endings_data.json`) stores `title` and `summary` for each of the 5 ending IDs (`trust_restored`, `follow_up_required`, `wrong_culprit`, `cover_up`, `escalation`), loaded by `EndingCopy` (pure loader/lookup, same pattern as `ArtifactFiller` / `DialogueData`).
   - *Alternative considered*: Putting ending titles/summaries in `EndingResolver` constants. Rejected so text edits never require code changes.

2. **Meeting → Ending transition and logging**
   - `MeetingPlaceholder` adds `%ContinueButton` (hidden/disabled while `grade_pending == true`, visible and enabled once graded or for no-report) and emits `continue_pressed`.
   - `Run._show_meeting` connects `meeting.continue_pressed` to `_show_ending`. When `_show_ending` resolves the ending, it logs `[ending] id=<ending> source=<ai|keywords|none>` (no report text) and swaps to `EndingScreen`.

3. **Blame context and offline indicator**
   - When `grade != null and grade.blamed_wrong_person` (both `wrong_culprit` and `cover_up` with both flags), `EndingScreen` shows a wrong-blame note and lists `not_to_blame` (and `not_sole_blame`, if non-empty) NPC names from `TruthSheet.root_cause` / `CaseTemplate`.
   - When `grade != null and grade.source == GradeResult.SOURCE_KEYWORDS`, `EndingScreen` shows `"Graded offline"` next to the feedback/scores.

4. **New case reset**
   - `EndingScreen` emits `new_case_pressed` when `%NewCaseButton` is pressed.
   - `Run._on_new_case_pressed` calls `GameState.reset_run()`, clears `grader`, and calls `_show_briefing()` (re-using the same `_ready()` briefing setup).

## Risks / Trade-offs

- [Text-heavy layout at 640×360] → Wrap the `EndingScreen` content in a `ScrollContainer` with `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` and compact font sizes/margins tuned for 640×360, keeping `%NewCaseButton` pinned in a footer outside the scroll area so it is always reachable. Verify in GUT and headless/browser with 4 chain facts, 600-char feedback, and both flag lines.
