extends GutTest
## Two-step ask, shown lines and the AI budget in GameState (specs/npc-ai-reply).

var _data: DialogueData
var _saved_config: AIConfig


func before_each() -> void:
	_saved_config = GameState.ai_config
	GameState.reset_run()
	_data = DialogueData.load_from("res://dialogue/dialogue_offline.json", GameState.case_template())


func after_each() -> void:
	GameState.ai_config = _saved_config
	GameState.reset_run()


func _start_case_where(fact_id: StringName, holder: String) -> void:
	for seed_value: int in range(1, 500):
		GameState.start_case(seed_value)
		if GameState.truth_sheet.knowledge.get(fact_id, "") == holder:
			break
	GameState.clock.start(900.0)
	GameState.clock.pause(&"test")


func _question(npc: StringName, id: StringName) -> DialogueData.Question:
	for question: DialogueData.Question in _data.questions_for(npc):
		if question.id == id:
			return question
	return null


func _config(url: String, budget: int) -> AIConfig:
	var config: AIConfig = AIConfig.new()
	config.backend_url = url
	config.run_call_budget = budget
	return config


func test_begin_ask_reveals_nothing_and_costs_nothing() -> void:
	_start_case_where(&"fact_lit_ticket_calendar", "npc:linh")
	var pending: GameState.PendingAsk = GameState.begin_ask(&"linh", _question(&"linh", &"linh_ticket_wording"))
	assert_true(pending.is_new)
	assert_eq(pending.expected_reveal, [&"fact_lit_ticket_calendar"] as Array[StringName])
	assert_eq(GameState.revealed_fact_ids, [] as Array[StringName])
	assert_false(GameState.is_asked(&"linh_ticket_wording"))
	assert_eq(RunClock.format_office_time(GameState.clock.office_minutes()), "09:00")


func test_finish_ask_reveals_costs_and_stores_the_line() -> void:
	_start_case_where(&"fact_lit_ticket_calendar", "npc:linh")
	var pending: GameState.PendingAsk = GameState.begin_ask(&"linh", _question(&"linh", &"linh_ticket_wording"))
	GameState.finish_ask(pending, "An AI line.")
	assert_eq(GameState.revealed_fact_ids, [&"fact_lit_ticket_calendar"] as Array[StringName])
	assert_true(GameState.is_asked(&"linh_ticket_wording"))
	assert_eq(RunClock.format_office_time(GameState.clock.office_minutes()), "09:15")
	assert_eq(GameState.shown_line(&"linh_ticket_wording"), "An AI line.")


func test_finishing_twice_counts_once() -> void:
	_start_case_where(&"fact_lit_ticket_calendar", "npc:linh")
	var pending: GameState.PendingAsk = GameState.begin_ask(&"linh", _question(&"linh", &"linh_ticket_wording"))
	GameState.finish_ask(pending, "Once.")
	GameState.finish_ask(pending, "Twice.")
	assert_eq(RunClock.format_office_time(GameState.clock.office_minutes()), "09:15")
	assert_eq(GameState.shown_line(&"linh_ticket_wording"), "Once.")


func test_re_ask_returns_the_stored_line_for_free() -> void:
	_start_case_where(&"fact_lit_ticket_calendar", "npc:linh")
	var question: DialogueData.Question = _question(&"linh", &"linh_ticket_wording")
	GameState.finish_ask(GameState.begin_ask(&"linh", question), "An AI line.")
	var again: GameState.PendingAsk = GameState.begin_ask(&"linh", question)
	assert_false(again.is_new)
	assert_eq(again.answer.text, "An AI line.")
	assert_eq(GameState.ask_question(&"linh", question).text, "An AI line.")
	assert_eq(RunClock.format_office_time(GameState.clock.office_minutes()), "09:15")


func test_ask_question_still_works_in_one_step() -> void:
	_start_case_where(&"fact_lit_ticket_calendar", "npc:linh")
	var answer: DialogueAnswer = GameState.ask_question(&"linh", _question(&"linh", &"linh_ticket_wording"))
	assert_eq(answer.reveals, &"fact_lit_ticket_calendar")
	assert_eq(GameState.shown_line(&"linh_ticket_wording"), answer.text)
	assert_eq(RunClock.format_office_time(GameState.clock.office_minutes()), "09:15")


func test_can_request_ai_needs_url_case_and_budget() -> void:
	GameState.ai_config = _config("http://backend.test/npc-reply", 2)
	assert_false(GameState.can_request_ai(), "no case yet")
	GameState.start_case(7)
	assert_true(GameState.can_request_ai())
	GameState.count_ai_call()
	GameState.count_ai_call()
	assert_false(GameState.can_request_ai(), "budget used up")
	GameState.ai_config = _config("", 40)
	GameState.start_case(8)
	assert_false(GameState.can_request_ai(), "empty url")


func test_budget_resets_with_the_run() -> void:
	GameState.ai_config = _config("http://backend.test/npc-reply", 1)
	GameState.start_case(7)
	GameState.count_ai_call()
	assert_false(GameState.can_request_ai())
	GameState.start_case(8)
	assert_true(GameState.can_request_ai(), "start_case resets")
	GameState.count_ai_call()
	GameState.reset_run()
	assert_eq(GameState.ai_calls_used, 0, "reset_run resets")


func test_reset_while_pending_reveals_nothing_in_the_new_run() -> void:
	_start_case_where(&"fact_lit_ticket_calendar", "npc:linh")
	var pending: GameState.PendingAsk = GameState.begin_ask(&"linh", _question(&"linh", &"linh_ticket_wording"))
	watch_signals(GameState)
	GameState.reset_run()
	assert_signal_emitted(GameState, "run_reset")
	GameState.start_case(7)
	GameState.finish_ask(pending, "Too late.")
	assert_eq(GameState.revealed_fact_ids, [] as Array[StringName])
	assert_false(GameState.is_asked(&"linh_ticket_wording"))
