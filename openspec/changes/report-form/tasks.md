# Tasks

## 1. Report data and stored result (test-first)

- [ ] 1.1 Write failing unit tests in `game/tests/unit/test_report_form_data.gd`: the
  shipped `game/report/report_form.json` loads with four sections in order (ids, terms
  事象 原因 対策 再発防止, English meanings), an instruction line and
  `max_chars_per_section` 600; a file with three sections, a duplicate id or a limit of 0
  is rejected. Implement `game/report/report_form_data.gd` and the JSON; verify they pass.
- [ ] 1.2 Write failing unit tests in `game/tests/unit/test_incident_report.gd`:
  `from_sections` trims each section and keeps all four ids; `none()` has
  `submitted = false` and no text; the all-blank check used by Submit report is true for
  spaces and line breaks only. Implement `game/report/incident_report.gd`; verify they pass.
- [ ] 1.3 Write failing unit tests in `game/tests/unit/test_report_clue_list.gd`: no
  reveals → empty; reveals A, B, C with C pinned → C (pinned), A, B; a pinned id that is
  not revealed is skipped; each entry's text and source equal `ClueCard.from_fact()` for
  that id over 10 seeds. Implement `game/report/report_clue_list.gd` (design D8); verify
  they pass.
- [ ] 1.4 Add `res://report/report_form.json` to `DATA_FILES` in
  `game/tests/unit/test_jp_font_coverage.gd`. If it fails, rebuild the subset font per
  `game/fonts/README.md` and run `godot --import` before GUT; verify the test passes.

## 2. GameState stores the report (test-first)

- [ ] 2.1 Write failing tests in `game/tests/integration/test_game_state.gd` (or a new
  `test_game_state_report.gd`): `report` is null on a new run; `set_report` stores the
  first report and ignores a second one; it prints exactly `[report] submitted` or
  `[report] none` and never the text; `reset_run()` and `start_case()` clear it.
  Implement in `game/game_state.gd`; verify they pass.

## 3. Report form screen (test-first)

- [ ] 3.1 Write failing integration tests in `game/tests/integration/test_report_form.gd`
  for every scenario in `specs/incident-report` that the form owns: labels and order from
  data, header with `17:00`, focus on 事象, Tab to 原因 with no tab inserted, multi-line
  text kept, counter `12 / 600`, typing at 600 and pasting 700 both cut to 600, limit 300
  from a test data file, Submit report disabled on blank and enabled with text,
  `report_chosen` emitted once on a double click with trimmed text, Submit nothing →
  confirm → `none()`, cancel keeps text, held-key echo events type nothing until a fresh
  press. Clue list: revealed clues shown with text and source, pinned first and marked,
  empty-state line "You found no clues today.", clicks and typing on the list change
  nothing, focus starts on 事象 and Tab from 再発防止 goes to Submit report.
- [ ] 3.2 Build `game/report/report_form.tscn` and `game/report/report_form.gd` per design
  D3–D5 and D8 (styled like the briefing screen, `%` unique names). Verify 3.1 passes.
- [ ] 3.3 Add a layout test at 640×360 with every template fact revealed (longest texts):
  the four sections and both buttons are fully inside the viewport and the clue list's
  last entry can be scrolled into view. Also save one screenshot at 640×360 with the
  longest facts and attach it to the PR. Verify the test passes.

## 4. Run flow and meeting placeholder (test-first)

- [ ] 4.1 Update `game/tests/integration/test_run_flow.gd`: time up shows the report form
  with `17:00` (not the meeting); held movement key through time up moves nothing and types
  nothing; clock stays stopped on the form; time up with the clue board or a dialogue open
  shows only the form; submit → meeting placeholder with "You handed in your report.";
  submit nothing → "You went into the meeting with no report."; a new run has no report.
  Verify the new tests fail.
- [ ] 4.2 Change `game/run/run.gd` (time up → form → `GameState.set_report` → placeholder)
  and add `game/run/meeting/meeting_placeholder.gd` with `show_choice` per design D6;
  update `test_meeting_placeholder_text`. Verify 4.1 and the full GUT suite pass:
  `godot --headless --path game -s addons/gut/gut_cmdln.gd`.
- [ ] 4.3 Update `docs/gdd.md` §10 (hard limit "up to 600 characters, tunable", Submit
  nothing asks to confirm and counts as "no report submitted", the player sees a read-only
  list of their revealed clues, pinned first, while writing) and verify it matches
  `specs/incident-report`.

## 5. Integration check

- [ ] 5.1 Export the web build
  (`godot --headless --path game --export-release "Web" ../build/web/index.html`), play to
  17:00 with a short `investigation_seconds` set only in a local test copy, and verify: the
  Japanese labels draw, the clue list shows what was revealed, typing and the counter work,
  both choices reach the right placeholder line, and the browser console shows no errors.
  Check paste (Ctrl+V / Cmd+V) in Chrome and Firefox; if it does not work, record it in
  `notes.md` and `playtest/` per the design risk and continue with typing only. Revert any
  local tuning.
- [ ] 5.2 Run `openspec validate report-form --strict` and verify it passes.

## Workflow follow-up

- Create the change issue (folder path, PR link, the `/opsx:propose` command) and open the
  PR on `change/report-form` with `Closes #<issue>`.
- Antigravity tests the web build against `specs/incident-report` and the run-flow delta.
- Archive the change after QA passes, then merge into `main`.
