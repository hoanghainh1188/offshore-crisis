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
- No grader request, no draft saving, no interactive clue board on the form (only the
  read-only list of D8), no language check.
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

### D8. Read-only clue list beside the sections

- `report_clue_list.gd` (`ReportClueList`, pure, `RefCounted`):
  `entries(revealed, board, sheet, template) -> Array[Entry]` where `Entry` has `text`,
  `source` and `pinned`. Pinned ids come first in `ClueBoardState.pinned_ids()` order (only
  if revealed), then the rest of `revealed_fact_ids` in reveal order. Text and source come
  from `ClueCard.from_fact()`, so the list can never drift from the clue cards. Unit-tested
  without UI.
- UI: a `ScrollContainer` on the right of the form with one non-focusable `Label` (word
  wrap on) per entry, "Pinned" as a small coloured tag. `focus_mode = FOCUS_NONE` on the
  scroll container and labels and `mouse_filter` so clicks do nothing but scroll; the
  wheel still scrolls. Text is not selectable, so nothing is copied into a section by
  accident (copying by hand is not a goal of this change).
- Layout at 640×360: header row, then a two-column `HBoxContainer`: sections column
  (~62% width, four sections with fixed-height `TextEdit`s, the buttons under them) and the
  clue column (~38%). If the four sections do not fit at minimum height, the sections
  column scrolls as a whole but the buttons stay pinned at the bottom. Checked by a test
  that reveals every template fact and by a screenshot at 640×360 (task 3.3).
- The form reads `GameState` once when it opens; reveals cannot happen after time up.

Alternative: open the full clue board over the form with its own key. Rejected for this
change: the board is interactive (pin/link/drag), would need its own focus rules on the
form, and Harry asked for a read-only list.

## Risks / Trade-offs

- [Player types Japanese in the sections; the subset font may not have those kanji on
  web] → The form asks for English. Rare missing glyphs are acceptable for this change;
  note it in the change notes for the grader change to revisit.
- [Player types Vietnamese with diacritics (ă, ơ, ư, ạ, ế, …); Noto Sans JP has Latin-1
  but not Latin Extended Additional, so many of these show as boxes on web. Vietnamese
  players are a main audience] → Same answer as Japanese: the form asks for English, so
  this is accepted for this change. Logged in `notes.md` as a candidate follow-up (add a
  Latin Extended font as a fallback).
- [Paste on web: browsers read the clipboard asynchronously and may ask for permission,
  so Ctrl+V / Cmd+V into a `TextEdit` may do nothing in the web build] → Task 5.1 checks
  paste by hand in Chrome and Firefox. If it does not work, this change ships with typing
  only (the form still works; the limit and counter are still tested with paste in GUT)
  and the gap is logged in `notes.md` and `playtest/` for a follow-up. No JavaScript
  bridge is added in this change.
- [Two-column layout is tight at 640×360] → Fixed-height sections, a scrolling clue
  column, and a layout test with every template fact revealed.
- [Cutting text in `text_changed` can move the caret or break an IME composition] → Only
  cut when over the limit; test typing and pasting at the limit; check once in the web
  build by hand.
- [600 is a soft "about" in the GDD, a hard limit here] → Value lives in data and can be
  tuned with a `playtest/tuning-log.md` entry. GDD §10 is updated to say "up to 600".
- [Report kept only in memory] → Fine for now: there is one run per session and the grader
  runs in the same session.
