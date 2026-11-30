# QA Report: `game-report-grading` (PR #38)

- **PR:** https://github.com/hoanghainh1188/offshore-crisis/pull/38
- **Branch:** `change/game-report-grading`
- **Commit:** `c88e58e7f5a49b7a1db0afc0121fe5fcb8cfcdb7` (`c88e58e`)
- **Specs:**
  - `openspec/changes/game-report-grading/specs/report-grading/spec.md`
  - `openspec/changes/game-report-grading/specs/incident-report/spec.md`
  - `openspec/changes/game-report-grading/specs/npc-ai-reply/spec.md`
- **Owner:** Claude Code
- **QA:** Antigravity
- **Date:** 2026-12-01

## Commands & Results

| Command | Dir | Result | Notes |
|---|---|---|---|
| `openspec validate game-report-grading --strict` | root | PASS | `Change 'game-report-grading' is valid` |
| `godot --headless --path game --import` | root | PASS | Exited with code 0 (Godot `4.7.2-stable`) |
| `godot --headless --path game -s addons/gut/gut_cmdln.gd` | root | PASS | 59/59 scripts, 498/498 tests passed, 50,179 asserts (94.059s) |
| `godot --headless --path game --export-release "Web" ../build/web/index.html` | root | PASS | Exited with code 0; exported `build/web/index.html`, `index.wasm`, `index.pck` |

## Additional Checks

| Check | Result | Evidence |
|---|---|---|
| `game/ai/ai_config.tres` ships with safe defaults (`grade_url = ""`, `grade_timeout_seconds = 25.0`, `backend_url = ""`) | PASS | Verified in `game/ai/ai_config.tres` and `game/tests/unit/test_ai_config.gd` (`test_shipped_config_has_safe_defaults`, `test_shipped_config_has_no_grade_url`) |
| No unauthorized Autoloads or project setting changes | PASS | `git diff origin/main -- game/project.godot` is empty (`ReportGrader` is a child of `Run`, not an Autoload) |
| Grade and AI logs never contain report text, feedback, or secrets | PASS | `grep -rn "\[grade\]" game/report/` shows only `GradeResult.log_line()` (scores + flags + attempt count) and `ReportGrader._on_grade_report_finished()` (`attempt <n> failed reason=<code>`); verified by `test_logs_after_keyword_fallback_hold_no_text` and `test_ai_grade_log_has_no_feedback` |
| Docs synced with spec (`docs/gdd.md` §10 & `playtest/tuning-log.md`) | PASS | `git diff origin/main -- docs/gdd.md playtest/tuning-log.md` matches retry rule, keyword scoring, AI-only ending flags, and `code_hid_known_facts` |
| Report form focus fix (`c88e58e`) logs zero engine errors | PASS | `game/tests/integration/test_report_form.gd` — `test_key_press_on_a_button_logs_no_error` (`assert_engine_error_count(0)`) passed |
| Web build interactive playtest (offline + local backend) | verified by owner run, not re-run | Headless Web export succeeded cleanly; interactive browser check (keyword fallback + local `vercel dev` backend) recorded in `openspec/changes/game-report-grading/notes.md` |

## Acceptance Criteria (`WHEN ... THEN ...` Scenarios)

### `specs/report-grading/spec.md` (ADDED Requirements)

| Requirement | Scenario | Status | Evidence |
|---|---|---|---|
| When a grade request is sent | Submit report with backend configured | PASS | `game/tests/integration/test_report_grader.gd` — `test_one_send_on_submit`; `game/tests/integration/test_run_grading.gd` — `test_meeting_waits_for_the_grade` |
| When a grade request is sent | Submit nothing | PASS | `game/tests/integration/test_run_grading.gd` — `test_submit_nothing_shows_its_line_at_once_and_sends_nothing` |
| When a grade request is sent | No backend configured | PASS | `game/tests/integration/test_report_grader.gd` — `test_no_backend_grades_by_keywords_at_once`; `game/tests/integration/test_run_grading.gd` — `test_no_backend_shows_the_handed_in_line_at_once` |
| Grade request content | Request from the run | PASS | `game/tests/unit/test_grade_request.gd` — `test_request_from_the_run`, `test_pins_keep_pin_order_and_reveals_keep_reveal_order` |
| Grade request content | No other run data | PASS | `game/tests/unit/test_grade_request.gd` — `test_exactly_six_fields_and_four_trimmed_sections`, `test_no_other_run_data` |
| Grade reply is checked by the game | Valid reply | PASS | `game/tests/unit/test_grade_reply_check.gd` — `test_valid_reply`, `test_flags_are_kept`; `game/tests/integration/test_report_grader.gd` — `test_valid_reply_is_stored_with_its_flags` |
| Grade reply is checked by the game | Score out of range | PASS | `game/tests/unit/test_grade_reply_check.gd` — `test_scores_out_of_range_or_not_whole` (`5`, `-1`, `4`) |
| Grade reply is checked by the game | Wrong types | PASS | `game/tests/unit/test_grade_reply_check.gd` — `test_scores_out_of_range_or_not_whole` (`1.5`, `"2"`), `test_flags_must_be_booleans` (`"false"`, `0`), `test_feedback_length` (`""`, `"   "`, 601 chars, `7`) |
| Grade reply is checked by the game | Extra field | PASS | `game/tests/unit/test_grade_reply_check.gd` — `test_extra_or_missing_field` (`grade.ending`) |
| Retry once, then fall back to keywords | First attempt bad, second good | PASS | `game/tests/integration/test_report_grader.gd` — `test_bad_then_good_sends_twice` |
| Retry once, then fall back to keywords | Both attempts fail | PASS | `game/tests/integration/test_report_grader.gd` — `test_two_timeouts_fall_back_to_keywords`, `test_server_errors_are_retried_and_never_a_third_send`, `test_network_and_bad_json_are_retried` |
| Retry once, then fall back to keywords | Request rejected | PASS | `game/tests/integration/test_report_grader.gd` — `test_http_400_is_not_retried`, `test_rate_limit_is_not_retried` |
| Grade request timeout | Backend never answers | PASS | `game/tests/integration/test_report_grader.gd` — `test_two_timeouts_fall_back_to_keywords`; `game/tests/unit/test_ai_client.gd` — `test_grade_timeout` |
| Keyword matching | Case and script do not matter | PASS | `game/tests/unit/test_keyword_grader.gd` — `test_case_and_script_do_not_matter` |
| Keyword matching | Vietnamese report | PASS | `game/tests/unit/test_keyword_grader.gd` — `test_vietnamese_report` |
| Keyword matching | Every fact has keywords | PASS | `game/tests/unit/test_grade_keywords.gd` — `test_every_chain_fact_has_keywords_and_a_vietnamese_one`, `test_every_fix_and_prevention_item_has_keywords_and_a_vietnamese_one`, `test_missing_vietnamese_is_rejected` |
| Keyword scoring | Good report scored by keywords | PASS | `game/tests/unit/test_keyword_grader.gd` — `test_good_report_scored_by_keywords`, `test_accuracy_reads_only_what_happened_and_root_cause` |
| Keyword scoring | Empty fix section | PASS | `game/tests/unit/test_keyword_grader.gd` — `test_empty_fix_section`, `test_fix_with_no_known_item_scores_one` |
| Keyword scoring | Omission costs honesty only | PASS | `game/tests/unit/test_keyword_grader.gd` — `test_omission_costs_honesty_only`, `test_honesty_counts_mentions_in_any_section` |
| Ending flags come only from the AI grade | AI value is kept | PASS | `game/tests/integration/test_report_grader.gd` — `test_valid_reply_is_stored_with_its_flags` |
| Ending flags come only from the AI grade | AI flag is kept | PASS | `game/tests/integration/test_report_grader.gd` — `test_ai_hid_flag_is_kept` |
| Ending flags come only from the AI grade | Keyword grade sets no flag | PASS | `game/tests/unit/test_keyword_grader.gd` — `test_keyword_grade_sets_no_flag`; `game/tests/integration/test_report_grader.gd` — `test_two_timeouts_fall_back_to_keywords` |
| Code check of hidden facts is recorded for tuning | Code check disagrees with the grader | PASS | `game/tests/integration/test_report_grader.gd` — `test_valid_reply_is_stored_with_its_flags`; `game/tests/unit/test_keyword_grader.gd` — `test_code_check_true_for_a_left_out_pinned_fact` |
| Code check of hidden facts is recorded for tuning | Pinned red herring left out | PASS | `game/tests/integration/test_report_grader.gd` — `test_pinned_red_herring_is_not_a_hidden_fact`; `game/tests/unit/test_keyword_grader.gd` — `test_code_check_ignores_a_pinned_red_herring` |
| One grade per run | New run while grading | PASS | `game/tests/integration/test_report_grader.gd` — `test_reset_while_pending_drops_the_grading`, `test_reset_during_the_second_attempt`, `test_new_run_clears_the_grade`, `test_grade_is_stored_once_per_run` |
| Grade logs hold no report text | Log after keyword fallback | PASS | `game/tests/integration/test_report_grader.gd` — `test_logs_after_keyword_fallback_hold_no_text`, `test_ai_grade_log_has_no_feedback` |

### `specs/incident-report/spec.md` (MODIFIED Requirements)

| Requirement | Scenario | Status | Evidence |
|---|---|---|---|
| Screen after the report choice | After submitting a report | PASS | `game/tests/integration/test_run_grading.gd` — `test_meeting_waits_for_the_grade`, `test_no_backend_shows_the_handed_in_line_at_once` |
| Screen after the report choice | While the report is graded | PASS | `game/tests/integration/test_run_grading.gd` — `test_meeting_waits_for_the_grade` (`17:00`, `"Tanaka-san is reading your report…"`, clock unchanged) |
| Screen after the report choice | After submitting nothing | PASS | `game/tests/integration/test_run_grading.gd` — `test_submit_nothing_shows_its_line_at_once_and_sends_nothing` |

### `specs/npc-ai-reply/spec.md` (MODIFIED Requirements)

| Requirement | Scenario | Status | Evidence |
|---|---|---|---|
| Fallback on any failure | Backend returns 503 | PASS | `game/tests/unit/test_npc_reply_result.gd` — `test_non_200_keeps_the_backend_code`; `game/tests/unit/test_ai_client.gd` — `test_error_codes` |
| Fallback on any failure | Model output and provider failures are told apart | PASS | `game/tests/unit/test_npc_reply_result.gd` — `test_model_output_and_provider_failures_are_told_apart` |
| Fallback on any failure | Non-200 without a known code | PASS | `game/tests/unit/test_npc_reply_result.gd` — `test_non_200_without_a_known_code` |
| Fallback on any failure | Unknown server error code | PASS | `game/tests/unit/test_npc_reply_result.gd` — `test_unknown_or_long_server_code` |
| Fallback on any failure | Body is not JSON | PASS | `game/tests/unit/test_npc_reply_result.gd` — `test_body_not_json` |

## Issues

None (blocking).

### Non-blocking note
- `game/report/report_grader.gd:93-96` (`_on_run_reset`): clears `_request_id` (via `_drop()`) and `_report = null`, but does not reset `_attempts = 0` or `_body = {}`. In current gameplay `Run._show_meeting()` creates a fresh `ReportGrader` per run so this cannot trigger, though resetting `_attempts = 0` and `_body = {}` in `_on_run_reset()` would make `ReportGrader` safe if a single instance is ever reused across runs.

## Verdict

**PASS** — `openspec validate --strict`, Godot import, full GUT suite (59/59 scripts, 498/498 tests), Web export, log/config hygiene checks, and all 34 acceptance scenarios across `report-grading`, `incident-report`, and `npc-ai-reply` passed with no blocking issues.
