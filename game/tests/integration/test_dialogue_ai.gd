extends GutTest
## Dialogue panel with the AI backend (specs/npc-ai-reply, npc-dialogue, clue-board),
## driven through a fake transport: no network.

const URL: String = "http://backend.test/npc-reply"
const AI_LINE: String = "Look, the ticket said calendar month. I built what it said."
const WAITING: String = DialoguePanel.WAITING_TEXT

var _panel: DialoguePanel
var _fake: FakeTransport
var _saved_config: AIConfig
var _data: DialogueData
var _fallbacks: Array[Array] = []


func before_each() -> void:
	_saved_config = GameState.ai_config
	GameState.reset_run()
	GameState.ai_config = _config(URL, 40)
	_fake = FakeTransport.new()
	AIClient.set_transport(_fake)
	_fallbacks = []
	_data = DialogueData.load_from("res://dialogue/dialogue_offline.json", GameState.case_template())


func after_each() -> void:
	GameState.ai_config = _saved_config
	AIClient.set_transport(HttpTransport.new())
	GameState.reset_run()


func _config(url: String, budget: int, timeout: float = 5.0) -> AIConfig:
	var config: AIConfig = AIConfig.new()
	config.backend_url = url
	config.run_call_budget = budget
	config.timeout_seconds = timeout
	return config


## A case where `holder` holds the ticket-calendar fact, the clock at 09:00 and frozen
## except for question costs.
func _start(holder: String) -> void:
	for seed_value: int in range(1, 500):
		GameState.start_case(seed_value)
		if GameState.truth_sheet.knowledge.get(&"fact_lit_ticket_calendar", "") == holder:
			break
	GameState.clock.start(900.0)
	GameState.clock.pause(&"test")
	_panel = (load("res://dialogue/dialogue_panel.tscn") as PackedScene).instantiate() as DialoguePanel
	add_child_autofree(_panel)
	_panel.ai_fallback.connect(func(npc: StringName, question: StringName, reason: String) -> void:
		_fallbacks.append([npc, question, reason]))
	await wait_process_frames(1)
	_panel.open(&"linh")


func _ask(question_id: StringName) -> void:
	_panel.question_button(question_id).pressed.emit()


func _reply(value: Variant, status: int = 200) -> void:
	_fake.answer_last(status, value)
	await wait_process_frames(2)


func _office_time() -> String:
	return RunClock.format_office_time(GameState.clock.office_minutes())


func _prewritten(question_id: StringName) -> String:
	for question: DialogueData.Question in _data.questions_for(&"linh"):
		if question.id == question_id:
			return DialogueRules.answer(question, &"linh", GameState.truth_sheet).text
	return ""


func _ai_paused() -> bool:
	# The test pause is held too, so check the reason set directly.
	return GameState.clock._pause_reasons.has(DialoguePanel.AI_WAIT)


func _press_esc() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)


func test_valid_reply_shows_the_ai_line_and_reveals_once() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	assert_eq(_fake.requests.size(), 1)
	assert_eq(_fake.requests[0]["body"]["fact_id"], "fact_lit_ticket_calendar")
	assert_eq(GameState.revealed_fact_ids, [] as Array[StringName], "nothing revealed while waiting")
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	assert_eq(_panel.shown_answer(), AI_LINE)
	assert_eq(GameState.revealed_fact_ids, [&"fact_lit_ticket_calendar"] as Array[StringName])
	assert_eq(_office_time(), "09:15")
	assert_eq(_fallbacks.size(), 0)


func test_extra_tag_falls_back_and_reveals_nothing() -> void:
	await _start("artifact:ticket")
	_ask(&"linh_ticket_wording")
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_coc_no_ticket"]))
	assert_eq(_panel.shown_answer(), _prewritten(&"linh_ticket_wording"))
	assert_eq(GameState.revealed_fact_ids, [] as Array[StringName])
	assert_eq(_fallbacks, [[&"linh", &"linh_ticket_wording", "check_failed"]])


func test_missing_tag_falls_back_and_still_reveals() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	await _reply(FakeTransport.ok_body(AI_LINE, []))
	assert_eq(_panel.shown_answer(), _prewritten(&"linh_ticket_wording"))
	assert_eq(GameState.revealed_fact_ids, [&"fact_lit_ticket_calendar"] as Array[StringName])


func test_server_errors_fall_back_with_their_reason() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	await _reply({"ok": false, "error": "not_configured"}, 503)
	_ask(&"linh_release_work")
	await _reply("<html>")
	_ask(&"linh_client_changes")
	await _reply({"ok": false, "error": "something new"})
	var reasons: Array = _fallbacks.map(func(entry: Array) -> String: return entry[2])
	assert_eq(reasons, ["http_503:not_configured", "bad_json", "unknown_error"])
	assert_eq(_panel.shown_answer(), _prewritten(&"linh_client_changes"))


func test_timeout_falls_back_and_releases_the_pause() -> void:
	GameState.ai_config = _config(URL, 40, 0.05)
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	assert_true(_ai_paused())
	await wait_for_signal(AIClient.npc_reply_finished, 2.0)
	await wait_process_frames(1)
	assert_eq(_panel.shown_answer(), _prewritten(&"linh_ticket_wording"))
	assert_false(_ai_paused())
	assert_eq(_fallbacks[0][2], "timeout")


func test_waiting_state_ignores_other_questions() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	assert_true(_panel.is_waiting())
	assert_eq(_panel.shown_answer(), WAITING)
	_ask(&"linh_release_work")
	assert_eq(_fake.requests.size(), 1, "no second request")
	assert_false(GameState.is_asked(&"linh_release_work"))
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	assert_false(_panel.is_waiting())


func test_clock_paused_while_waiting_and_released_after() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	assert_true(_ai_paused())
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	assert_false(_ai_paused())
	_ask(&"linh_release_work")
	_fake.fail_last(HTTPRequest.RESULT_CANT_CONNECT)
	await wait_process_frames(2)
	assert_false(_ai_paused(), "released on a network error")


func test_slow_reply_costs_no_real_time() -> void:
	await _start("npc:linh")
	GameState.clock.resume(&"test")
	_ask(&"linh_ticket_wording")
	var before: float = GameState.clock.remaining_seconds
	GameState.clock.tick(5.0)  # Five real seconds of waiting.
	assert_eq(GameState.clock.remaining_seconds, before)
	assert_eq(_office_time(), "09:00")
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	GameState.clock.pause(&"test")
	assert_eq(_office_time(), "09:15")


func test_esc_while_waiting_finishes_with_the_prewritten_answer() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	await _press_esc()
	assert_false(_panel.is_open())
	assert_false(_ai_paused())
	assert_true(GameState.is_asked(&"linh_ticket_wording"))
	assert_eq(GameState.revealed_fact_ids, [&"fact_lit_ticket_calendar"] as Array[StringName])
	assert_eq(_office_time(), "09:15")
	assert_eq(GameState.shown_line(&"linh_ticket_wording"), _prewritten(&"linh_ticket_wording"))
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	assert_eq(GameState.shown_line(&"linh_ticket_wording"), _prewritten(&"linh_ticket_wording"),
		"late reply changes nothing")
	assert_eq(_office_time(), "09:15")


func test_budget_used_up_sends_nothing_and_a_new_run_sends_again() -> void:
	GameState.ai_config = _config(URL, 2)
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	_ask(&"linh_release_work")
	await _reply({"ok": false, "error": "provider_error"}, 502)
	_ask(&"linh_client_changes")
	assert_eq(_fake.requests.size(), 2, "budget used up")
	assert_false(_panel.is_waiting())
	assert_eq(_panel.shown_answer(), _prewritten(&"linh_client_changes"))
	GameState.start_case(11)
	_panel.open(&"linh")
	_ask(&"linh_release_work")
	assert_eq(_fake.requests.size(), 3, "new run, full budget")


func test_empty_url_sends_nothing() -> void:
	GameState.ai_config = _config("", 40)
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	assert_eq(_fake.requests.size(), 0)
	assert_eq(_panel.shown_answer(), _prewritten(&"linh_ticket_wording"))
	assert_eq(_office_time(), "09:15")


func test_re_ask_shows_the_stored_ai_line_without_a_request() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	_ask(&"linh_release_work")
	await _reply(FakeTransport.ok_body("Shipped on time.", []))
	_ask(&"linh_ticket_wording")
	assert_eq(_fake.requests.size(), 2)
	assert_eq(_panel.shown_answer(), AI_LINE)
	assert_eq(_office_time(), "09:30")


func test_history_lists_earlier_questions_to_the_npc() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	_ask(&"linh_release_work")
	assert_eq(_fake.requests[1]["body"]["history"],
		[{"question_id": "linh_ticket_wording", "fact_id": "fact_lit_ticket_calendar"}])


func test_run_reset_while_waiting_drops_the_ask() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	GameState.start_case(11)
	assert_false(_panel.is_waiting())
	assert_false(_ai_paused())
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	assert_eq(GameState.revealed_fact_ids, [] as Array[StringName])
	assert_false(GameState.is_asked(&"linh_ticket_wording"))


func test_reset_run_while_waiting_releases_the_old_clock() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	var old_clock: RunClock = GameState.clock
	GameState.reset_run()
	assert_false(_panel.is_waiting())
	assert_false(old_clock._pause_reasons.has(DialoguePanel.AI_WAIT))
	assert_false(_ai_paused())
	assert_eq(_panel.shown_answer(), "", "no stale waiting text")


func test_freeing_the_panel_while_waiting_releases_the_pause() -> void:
	await _start("npc:linh")
	_ask(&"linh_ticket_wording")
	_panel.free()
	assert_false(_ai_paused())
	await _reply(FakeTransport.ok_body(AI_LINE, ["fact_lit_ticket_calendar"]))
	assert_false(GameState.is_asked(&"linh_ticket_wording"))
