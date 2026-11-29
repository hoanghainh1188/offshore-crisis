# Design

## Context

- `Run` (`game/run/run.gd`) swaps one child screen at a time: briefing → office → meeting
  placeholder. On `time_up` it frees the office (and every panel inside it) and shows
  `run/meeting/meeting_placeholder.tscn`. The clock is already stopped at that point.
- `GameState` holds per-run data that later screens read (truth sheet, revealed facts,
  clue board) and clears it in `reset_run()` / `start_case()`.
- Web has no system fonts. Japanese text must exist in `fonts/noto_sans_jp_subset.ttf`, and
  `tests/unit/test_jp_font_coverage.gd` checks a fixed list of data files.
- The grader (`POST /grade-report`) and endings are later changes. This change only
  produces their input. See proposal.md for scope.

## Goals / Non-Goals

**Goals:**
- One new screen between "time up" and the meeting placeholder, built like the briefing
  screen (a `Control` scene with a script and `%` unique names).
- A small, typed stored result that the grader change can read without touching the form.

**Non-Goals:**
- No grader request, no draft saving, no clue board on the form, no language check.
- No change to the clock, the office panels or the AI client.

## Decisions

### D1. New `game/report/` folder

- `report_form.json`: the four sections (`id`, `term`, `meaning`), the English
  instruction line, and `max_chars_per_section` (600). JSON, not `.tres`, because the font
  coverage test already scans JSON data and Harry edits these lines like other text data.
- `report_form_data.gd` (`ReportFormData`): loads and checks the JSON (exactly four
  sections with ids `what_happened`, `root_cause`, `immediate_fix`, `prevention`; a
  positive limit). A broken file fails loudly at load with `push_error` and a test.
- `incident_report.gd` (`IncidentReport`, `RefCounted`): the stored result.
  `submitted: bool` and `sections: Dictionary[StringName, String]` (trimmed, empty when
  `submitted` is false). Built only through `IncidentReport.from_sections(texts)` and
  `IncidentReport.none()`, so the trim and "no text when none" rules live in one place and
  are unit-tested without UI.
- `report_form.tscn` + `report_form.gd` (`ReportForm`): the UI. Emits
  `report_chosen(report: IncidentReport)` once.

Alternative: put everything in the meeting folder. Rejected: the report is a capability
of its own (specs/incident-report) and the grader change will add files next to it.

### D2. `Run` owns the flow; `GameState` owns the result

`Run._on_time_up` shows the report form. On `report_chosen`, `Run` calls
`GameState.set_report(report)`, which stores it only if no report choice exists yet
(`GameState.report` is `null` until then) and prints the single `[report] ...` line. Then
`Run` shows the meeting placeholder. `reset_run()` and `start_case()` set `report = null`.

Why: matches how the briefing hands off to `Run`, keeps the form free of autoload writes
(easier to test), and the guard in `GameState` makes "once per run" true even if a signal
fires twice. The form also disables both buttons on the first choice.

### D3. Section input: `TextEdit` with a hard cap

- `TextEdit` (multi-line, word wrap on). On `text_changed`, if the text is longer than the
  limit, cut it to the limit and restore the caret to the end of the kept text. This
  covers typing and pasting in one place. Counter label updates on the same signal.
- Tab: set `TextEdit` so Tab moves focus (`ui_focus_next`). If the Godot 4.7 property for
  this is not available on `TextEdit`, handle `ui_focus_next` / `ui_focus_prev` in
  `_gui_input` and call `accept_event()`. Verified by the "Tab moves to the next section"
  test, whichever path is used.
- Focus order: 事象 → 原因 → 対策 → 再発防止 → Submit report → Submit nothing.

Alternative: `LineEdit`. Rejected: answers are paragraphs, and `LineEdit` drops line breaks.

### D4. Held movement keys do not type

The player may be holding W/A/S/D when the form appears with focus in 事象. The OS sends
key echo events, which `TextEdit` would insert. The form ignores echo key events in the
sections until it has seen one non-echo key press after opening (`_input` filter, then
`set_input_as_handled()`). A fresh press of the same key types normally.

Alternative: delay focus until all keys are released. Rejected: harder to test and makes
the first keystroke depend on timing.

### D5. Submit nothing uses a `ConfirmationDialog`

Text: "Go into the meeting with no report? The client will see that you brought nothing."
OK = confirm, Cancel = back to the form. The dialog's Cancel has focus by default, so a
stray Enter does not throw away a report.

### D6. Meeting placeholder gets a tiny script

`meeting_placeholder.gd` with `func show_choice(report: IncidentReport) -> void` sets the
message line ("You handed in your report." / "You went into the meeting with no report.")
and the placeholder note now says grading and the ending come later. The old line
"The meeting with the client has started." moves to the report form header together with
"Your report is due."

### D7. Font

All Japanese on the form comes from `report_form.json`. Add it to `DATA_FILES` in the font
coverage test. If any of 事 象 原 因 対 策 再 発 防 止 is missing, rebuild the subset with the
steps in `fonts/README.md` (no license change: same OFL font). The UI scripts use no
other non-ASCII characters.

## Risks / Trade-offs

- [Player types Japanese in the sections; the subset font may not have those kanji on
  web] → The form asks for English. Rare missing glyphs are acceptable for this change;
  note it in the change notes for the grader change to revisit.
- [Cutting text in `text_changed` can move the caret or break an IME composition] → Only
  cut when over the limit; test typing and pasting at the limit; check once in the web
  build by hand.
- [600 is a soft "about" in the GDD, a hard limit here] → Value lives in data and can be
  tuned with a `playtest/tuning-log.md` entry. GDD §10 is updated to say "up to 600".
- [Report kept only in memory] → Fine for now: there is one run per session and the grader
  runs in the same session.
