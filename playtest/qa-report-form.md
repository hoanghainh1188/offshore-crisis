# QA Report: `report-form` (PR #35)

- **PR:** https://github.com/hoanghainh1188/offshore-crisis/pull/35 (`change/report-form`)
- **Commit:** `5541e292f690eb9d7b22bf4a93317964c775e343` (`5541e29`)
- **Specs:**
  - `openspec/changes/report-form/specs/incident-report/spec.md`
  - `openspec/changes/report-form/specs/run-flow/spec.md`
- **Owner:** Claude Code
- **QA:** Antigravity
- **Date:** 2026-11-29

## Commands & Results

| Command | Directory | Result | Notes |
|---|---|---|---|
| `openspec validate report-form --strict` | repo root | PASS | `Change 'report-form' is valid` |
| `godot --headless --path game --import` | repo root | PASS | Exited with code 0 |
| `godot --headless --path game -s addons/gut/gut_cmdln.gd` | repo root | PASS | 53/53 scripts, 425/425 tests passed, 49,831 asserts (91.689s) |
| `godot --headless --path game --export-release "Web" ../build/web/index.html` | repo root | PASS | Exited with code 0, exported to `build/web/index.html` |

## Additional Checks

- **640×360 Layout Screenshot:** Inspected `openspec/changes/report-form/report_form_640x360.png` — `17:00` header, 4 sections (`事象 What happened`, `原因 Root cause`, `対策 Immediate fix`, `再発防止 Prevention`) with `n / 600` counters, `Submit nothing` / `Submit report` buttons, and the right-hand `Your clues` list (`Pinned` tag + `— Source` lines) all fit cleanly within 640×360 with no box glyphs.
- **External Clipboard Paste (Chrome / Firefox web build):** Not executed in this headless/automated QA pass (noted in PR #35 Test Plan and `openspec/changes/report-form/notes.md` as a manual browser check for Harry, with typing-only fallback documented as an accepted risk).

## Acceptance Criteria (`WHEN ... THEN ...` Scenarios)

### `specs/incident-report/spec.md`

| Requirement | Scenario | Status | Evidence (GUT Test) |
|---|---|---|---|
| Report form has four sections | Form opens | PASS | `game/tests/integration/test_report_form.gd` — `test_four_empty_sections_in_order` |
| Report form has four sections | Section labels render on web | PASS | `game/tests/unit/test_jp_font_coverage.gd` — `test_every_data_file_is_covered`; `game/tests/integration/test_report_form.gd` — `test_form_uses_the_japanese_font_theme` |
| Report form has four sections | Edit a label in data | PASS | `game/tests/integration/test_report_form.gd` — `test_labels_come_from_data`; `game/tests/unit/test_report_form_data.gd` — `test_other_limit_and_label_load` |
| Report form has four sections | First section has focus | PASS | `game/tests/integration/test_report_form.gd` — `test_first_section_has_focus` |
| Report form lists the revealed clues | Revealed clues are listed | PASS | `game/tests/integration/test_report_form.gd` — `test_revealed_clues_are_listed_with_card_text_and_source`; `game/tests/unit/test_report_clue_list.gd` — `test_text_and_source_match_clue_cards` |
| Report form lists the revealed clues | Pinned clues come first | PASS | `game/tests/integration/test_report_form.gd` — `test_pinned_clues_come_first_and_are_marked`; `game/tests/unit/test_report_clue_list.gd` — `test_pinned_first_then_reveal_order`, `test_pinned_keeps_pin_order` |
| Report form lists the revealed clues | No clues revealed | PASS | `game/tests/integration/test_report_form.gd` — `test_no_clues_shows_empty_state`; `game/tests/unit/test_report_clue_list.gd` — `test_no_reveals_is_empty` |
| Report form lists the revealed clues | List is not editable | PASS | `game/tests/integration/test_report_form.gd` — `test_clue_list_is_not_editable_or_focusable`; `game/tests/integration/test_report_form_layout.gd` — `test_click_on_a_clue_changes_nothing` |
| Report form lists the revealed clues | List does not take focus on open | PASS | `game/tests/integration/test_report_form.gd` — `test_focus_skips_the_clue_list` |
| Report form lists the revealed clues | Long list fits the screen | PASS | `game/tests/integration/test_report_form_layout.gd` — `test_every_revealed_fact_is_listed`, `test_sections_and_buttons_stay_on_screen`, `test_clue_list_scrolls_inside_its_area` |
| Sections accept multi-line free text | Type a multi-line answer | PASS | `game/tests/integration/test_report_form.gd` — `test_multi_line_text_is_kept`; `game/tests/unit/test_incident_report.gd` — `test_multiline_text_kept_inside` |
| Sections accept multi-line free text | Tab moves to the next section | PASS | `game/tests/integration/test_report_form.gd` — `test_tab_moves_to_next_section_without_a_tab_character` |
| Each section has a character limit | Counter updates while typing | PASS | `game/tests/integration/test_report_form.gd` — `test_counter_updates_while_typing` |
| Each section has a character limit | Typing at the limit | PASS | `game/tests/integration/test_report_form.gd` — `test_typing_at_the_limit_changes_nothing` |
| Each section has a character limit | Pasting past the limit | PASS | `game/tests/integration/test_report_form.gd` — `test_pasting_past_the_limit_is_cut`, `test_paste_in_the_middle_keeps_existing_text`, `test_paste_over_a_selection_at_the_limit_is_cut` |
| Each section has a character limit | Limit comes from data | PASS | `game/tests/integration/test_report_form.gd` — `test_limit_comes_from_data`; `game/tests/unit/test_report_form_data.gd` — `test_other_limit_and_label_load` |
| Report form has no countdown | Waiting on the form | PASS | `game/tests/integration/test_run_flow.gd` — `test_report_form_has_no_countdown` |
| Player can submit the report | Submit disabled on an empty form | PASS | `game/tests/integration/test_report_form.gd` — `test_submit_disabled_when_blank` |
| Player can submit the report | Submit a partial report | PASS | `game/tests/integration/test_report_form.gd` — `test_submit_partial_report_once_with_trimmed_text` |
| Player can submit the report | Submit a full report | PASS | `game/tests/integration/test_report_form.gd` — `test_submit_full_report` |
| Player can submit nothing | Confirm submit nothing | PASS | `game/tests/integration/test_report_form.gd` — `test_submit_nothing_asks_first`, `test_confirm_submit_nothing_keeps_no_text` |
| Player can submit nothing | Cancel submit nothing | PASS | `game/tests/integration/test_report_form.gd` — `test_cancel_submit_nothing_keeps_text` |
| Player can submit nothing | Submit nothing with text typed | PASS | `game/tests/integration/test_report_form.gd` — `test_confirm_submit_nothing_keeps_no_text` |
| Report choice is made once per run | Double click on Submit report | PASS | `game/tests/integration/test_report_form.gd` — `test_submit_partial_report_once_with_trimmed_text`; `game/tests/integration/test_game_state_report.gd` — `test_second_choice_is_ignored` |
| Report choice is made once per run | New run clears the report | PASS | `game/tests/integration/test_run_flow.gd` — `test_new_run_has_no_report`; `game/tests/integration/test_game_state_report.gd` — `test_reset_run_clears_the_report`, `test_start_case_clears_the_report` |
| Report text stays out of the log | Log after submitting | PASS | `game/tests/integration/test_game_state_report.gd` — `test_log_line_for_submitted_has_no_text` |
| Report text stays out of the log | Log after submitting nothing | PASS | `game/tests/integration/test_game_state_report.gd` — `test_log_line_for_none` |
| Screen after the report choice | After submitting a report | PASS | `game/tests/integration/test_run_flow.gd` — `test_submit_report_shows_meeting_and_stores_it`, `test_meeting_placeholder_text` |
| Screen after the report choice | After submitting nothing | PASS | `game/tests/integration/test_run_flow.gd` — `test_submit_nothing_shows_meeting_with_no_report`, `test_meeting_placeholder_text` |

### `specs/run-flow/spec.md`

| Requirement | Scenario | Status | Evidence (GUT Test) |
|---|---|---|---|
| Time up moves the player to the meeting | Countdown reaches zero | PASS | `game/tests/integration/test_run_flow.gd` — `test_time_up_shows_report_form_and_stops_clock` |
| Time up moves the player to the meeting | Interrupted mid-walk | PASS | `game/tests/integration/test_run_flow.gd` — `test_holding_movement_through_time_up`; `game/tests/integration/test_report_form.gd` — `test_held_key_echo_types_nothing_until_a_fresh_press`, `test_modifier_press_does_not_arm_typing` |
| Time up moves the player to the meeting | Clock is stopped on the meeting screen | PASS | `game/tests/integration/test_run_flow.gd` — `test_time_up_shows_report_form_and_stops_clock`, `test_report_form_has_no_countdown` |
| Time up moves the player to the meeting | Interrupted with a panel open | PASS | `game/tests/integration/test_run_flow.gd` — `test_time_up_with_dialogue_open_shows_only_the_form` |

## Bugs Found

None.
