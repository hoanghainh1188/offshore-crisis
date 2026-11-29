# QA Report: `game-ai-client`

- **Commit:** `e47f2488073ab7c8674fdf7c27c10f07e4c13de5` (`e47f248`)
- **Specs:**
  - `openspec/changes/game-ai-client/specs/npc-ai-reply/spec.md`
  - `openspec/changes/game-ai-client/specs/npc-dialogue/spec.md`
  - `openspec/changes/game-ai-client/specs/clue-board/spec.md`
- **Owner:** Claude Code
- **QA:** Antigravity
- **Date:** 2026-11-29

## Commands & Results

| Command | Directory | Result | Notes |
|---|---|---|---|
| `godot --headless --path game --import` | repo root | PASS | Exited with code 0 |
| `godot --headless --path game -s addons/gut/gut_cmdln.gd` | repo root | PASS | 47/47 scripts, 362/362 tests passed, 49,485 asserts (85.931s) |
| `openspec validate game-ai-client --strict` | repo root | PASS | `Change 'game-ai-client' is valid` |
| `godot --headless --path game --export-release "Web" ../build/web/index.html` | repo root | PASS | Exited with code 0, exported to `build/web/index.html` |

## Additional Checks

| Check | Result | Evidence |
|---|---|---|
| `game/ai/ai_config.tres` ships with `backend_url = ""` | PASS | `backend_url = ""` in `game/ai/ai_config.tres:7`; verified by `game/tests/unit/test_ai_config.gd` (`test_shipped_config_has_safe_defaults`) |
| `game/project.godot` changes only by one `[autoload]` line | PASS | `git diff main -- game/project.godot` shows only `+AIClient="*res://ai/ai_client.gd"` under `[autoload]` |
| No request body contains text | PASS | `game/tests/unit/test_npc_reply_request.gd` (`test_no_hidden_truth_in_any_request` sweeps 20 seeds × all NPCs × all questions; `test_body_has_exactly_the_contract_fields`) |
| Only log line is `[ai] fallback <npc> <question> reason=<code>` | PASS | `grep -rn "\[ai\]" game/` returns only `game/dialogue/dialogue_panel.gd:216`: `print("[ai] fallback %s %s reason=%s" % [pending.npc_id, pending.question.id, reason])` |
| Web build playtest with empty `backend_url` (`http://localhost:8060`) | PASS | Briefing Screen -> Start -> Office Room -> Linh (`E`) -> asked `What were you working on for release 2.3?`: pre-written line shown immediately, clock jumped +15 min (`09:37` -> `10:00` incl. passive time), `✓ ` marker added, `C` opened Clue Board on top of dialogue panel, 0 console/network errors |

## Acceptance Criteria (`WHEN ... THEN ...` Scenarios)

### `specs/npc-ai-reply/spec.md`

| Requirement | Scenario | Status | Evidence (GUT Test) |
|---|---|---|---|
| When a request is sent | First ask with backend configured | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_valid_reply_shows_the_ai_line_and_reveals_once`; `game/tests/unit/test_ai_client.gd` — `test_ids_are_unique_and_requests_are_recorded` |
| When a request is sent | Ask again | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_re_ask_shows_the_stored_ai_line_without_a_request` |
| When a request is sent | No backend configured | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_empty_url_sends_nothing`; `game/tests/unit/test_game_state_ask.gd` — `test_can_request_ai_needs_url_case_and_budget` |
| Request holds ids only | NPC holds the fact | PASS | `game/tests/unit/test_npc_reply_request.gd` — `test_held_fact_is_sent` |
| Request holds ids only | NPC does not hold the fact | PASS | `game/tests/unit/test_npc_reply_request.gd` — `test_fact_held_elsewhere_is_null` |
| Request holds ids only | No hidden truth in the request | PASS | `game/tests/unit/test_npc_reply_request.gd` — `test_no_hidden_truth_in_any_request`, `test_body_has_exactly_the_contract_fields` |
| Request history | Earlier questions to the same NPC | PASS | `game/tests/unit/test_npc_reply_request.gd` — `test_history_is_last_three_oldest_first`; `game/tests/integration/test_dialogue_ai.gd` — `test_history_lists_earlier_questions_to_the_npc` (NPC filtering via `_earlier_questions` in `game/dialogue/dialogue_panel.gd`) |
| Request history | First question to an NPC | PASS | `game/tests/unit/test_npc_reply_request.gd` — `test_first_question_has_empty_history` |
| Reply is checked against the expected reveal | Valid reply that reveals the held fact | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_valid_reply_shows_the_ai_line_and_reveals_once`; `game/tests/unit/test_npc_reply_check.gd` — `test_exact_match_is_accepted` |
| Reply is checked against the expected reveal | Reply tags an extra fact | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_extra_tag_falls_back_and_reveals_nothing`; `game/tests/unit/test_npc_reply_check.gd` — `test_extra_id_is_rejected` |
| Reply is checked against the expected reveal | Reply misses the held fact | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_missing_tag_falls_back_and_still_reveals`; `game/tests/unit/test_npc_reply_check.gd` — `test_missing_id_is_rejected` |
| Reply is checked against the expected reveal | Wrong types | PASS | `game/tests/unit/test_npc_reply_check.gd` — `test_non_string_line_is_rejected`, `test_non_string_id_is_rejected`, `test_duplicate_id_is_rejected` |
| Reply is checked against the expected reveal | Empty line | PASS | `game/tests/unit/test_npc_reply_check.gd` — `test_line_length_bounds` |
| Reveal and time cost do not depend on the AI | Same outcome on fallback | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_valid_reply_shows_the_ai_line_and_reveals_once`, `test_empty_url_sends_nothing`, `test_missing_tag_falls_back_and_still_reveals`, `test_extra_tag_falls_back_and_reveals_nothing` |
| Clock pauses while waiting | Slow reply | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_slow_reply_costs_no_real_time` |
| Clock pauses while waiting | Pause released on error | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_clock_paused_while_waiting_and_released_after` |
| Waiting state in the panel | Waiting indicator | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_waiting_state_ignores_other_questions` |
| Closing while waiting | Close while waiting | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_esc_while_waiting_finishes_with_the_prewritten_answer` |
| Pending ask ends with the run | New run while waiting | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_run_reset_while_waiting_drops_the_ask`, `test_reset_run_while_waiting_releases_the_old_clock`; `game/tests/unit/test_game_state_ask.gd` — `test_reset_while_pending_reveals_nothing_in_the_new_run` |
| Request timeout | Backend never answers | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_timeout_falls_back_and_releases_the_pause`; `game/tests/unit/test_ai_client.gd` — `test_timeout_then_late_answer_emits_nothing_more` |
| Per-run call budget | Budget used up | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_budget_used_up_sends_nothing_and_a_new_run_sends_again`; `game/tests/unit/test_game_state_ask.gd` — `test_can_request_ai_needs_url_case_and_budget` |
| Per-run call budget | New run | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_budget_used_up_sends_nothing_and_a_new_run_sends_again`; `game/tests/unit/test_game_state_ask.gd` — `test_budget_resets_with_the_run` |
| Fallback on any failure | Backend returns 503 | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_server_errors_fall_back_with_their_reason`; `game/tests/unit/test_npc_reply_result.gd` — `test_non_200_status` |
| Fallback on any failure | Unknown server error code | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_server_errors_fall_back_with_their_reason`; `game/tests/unit/test_npc_reply_result.gd` — `test_unknown_or_long_server_code` |
| Fallback on any failure | Body is not JSON | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_server_errors_fall_back_with_their_reason`; `game/tests/unit/test_npc_reply_result.gd` — `test_body_not_json` |
| Re-ask shows the first shown line | AI line repeated | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_re_ask_shows_the_stored_ai_line_without_a_request`; `game/tests/unit/test_game_state_ask.gd` — `test_re_ask_returns_the_stored_line_for_free` |

### `specs/npc-dialogue/spec.md`

| Requirement | Scenario | Status | Evidence (GUT Test) |
|---|---|---|---|
| Answer follows the Truth Sheet and attitude | NPC holds the fact | PASS | `game/tests/unit/test_dialogue_rules.gd` — `test_holder_gets_the_holds_answer_for_their_attitude` |
| Answer follows the Truth Sheet and attitude | Fact held elsewhere | PASS | `game/tests/unit/test_dialogue_rules.gd` — `test_fact_held_elsewhere_gets_a_non_answer` |
| Answer follows the Truth Sheet and attitude | Fact not in this case | PASS | `game/tests/unit/test_dialogue_rules.gd` — `test_fact_not_in_this_case_gets_a_non_answer` |
| Answer follows the Truth Sheet and attitude | AI phrasing keeps the rule | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_extra_tag_falls_back_and_reveals_nothing`; `game/tests/unit/test_npc_reply_request.gd` — `test_fact_held_elsewhere_is_null` |
| Asking costs in-game time once | First ask | PASS | `game/tests/integration/test_asking.gd` — `test_first_ask_reveals_and_costs_fifteen_minutes` |
| Asking costs in-game time once | Remote first ask | PASS | `game/tests/integration/test_asking.gd` — `test_remote_first_ask_costs_thirty_minutes_and_repeat_is_free` |
| Asking costs in-game time once | Ask again | PASS | `game/tests/integration/test_asking.gd` — `test_asking_again_is_free_and_reveals_nothing_new` |
| Asking costs in-game time once | Remote ask again | PASS | `game/tests/integration/test_asking.gd` — `test_remote_first_ask_costs_thirty_minutes_and_repeat_is_free` |
| Asking costs in-game time once | Marked as asked | PASS | `game/tests/integration/test_dialogue_panel.gd` — `test_asking_shows_the_answer_and_marks_it`, `test_asked_marker_survives_reopening` |
| Asking costs in-game time once | Question that ends the day | PASS | `game/tests/integration/test_asking.gd` — `test_question_at_four_fifty_ends_the_day_and_still_reveals` |
| Asking costs in-game time once | Remote question that ends the day | PASS | `game/tests/integration/test_asking.gd` — `test_remote_question_at_four_thirty_five_ends_the_day` |
| Asking costs in-game time once | Waiting for the AI does not cost real time | PASS | `game/tests/integration/test_dialogue_ai.gd` — `test_slow_reply_costs_no_real_time` |

### `specs/clue-board/spec.md`

| Requirement | Scenario | Status | Evidence (GUT Test) |
|---|---|---|---|
| Board key opens and closes the board anywhere in the investigation | Open from the office | PASS | `game/tests/integration/test_office_clue_board.gd` — `test_board_key_opens_board_in_the_office_and_freezes_player` |
| Board key opens and closes the board anywhere in the investigation | Toggle closed | PASS | `game/tests/integration/test_clue_board.gd` — `test_board_key_toggles`; `game/tests/integration/test_office_clue_board.gd` — `test_board_key_closes_board_over_viewer_and_keeps_viewer` |
| Board key opens and closes the board anywhere in the investigation | Open over the viewer | PASS | `game/tests/integration/test_office_clue_board.gd` — `test_board_over_viewer_one_esc_closes_only_board` |
| Board key opens and closes the board anywhere in the investigation | Open over the dialogue panel | PASS | `game/tests/integration/test_office_board_ai_wait.gd` — `test_board_opens_over_the_panel_when_nothing_is_pending`; `game/tests/integration/test_office_clue_board.gd` — `test_board_over_dialogue_one_esc_closes_only_board` |
| Board key opens and closes the board anywhere in the investigation | Not while an AI reply is pending | PASS | `game/tests/integration/test_office_board_ai_wait.gd` — `test_board_key_ignored_while_waiting` |
| Board key opens and closes the board anywhere in the investigation | Not on the briefing screen | PASS | `game/tests/integration/test_run_clue_board.gd` — `test_board_key_on_briefing_opens_nothing` |

## Bugs Found

None.
