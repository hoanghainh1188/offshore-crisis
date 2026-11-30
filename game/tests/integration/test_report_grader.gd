extends GutTest
## One grading per submitted report (specs/report-grading), driven through a fake transport.

const URL: String = "http://backend.test/grade-report"

var _grader: ReportGrader
var _fake: FakeTransport
var _saved_config: AIConfig
var _ready_grades: Array[GradeResult] = []
var _logs: Array[String] = []


func before_each() -> void:
	_saved_config = GameState.ai_config
	GameState.reset_run()
	GameState.ai_config = _config(URL)
	_fake = FakeTransport.new()
	AIClient.set_transport(_fake)
	_ready_grades = []
	_logs = []
	_grader = ReportGrader.new()
	add_child_autofree(_grader)
	_grader.grade_ready.connect(func(grade: GradeResult) -> void: _ready_grades.append(grade))
	_grader.logged.connect(func(line: String) -> void: _logs.append(line))


func after_each() -> void:
	GameState.ai_config = _saved_config
	AIClient.set_transport(HttpTransport.new())
	GameState.reset_run()


func _config(url: String, timeout: float = 5.0) -> AIConfig:
	var config: AIConfig = AIConfig.new()
	config.grade_url = url
	config.grade_timeout_seconds = timeout
	return config


## chat_only_change, Minh's red herring, the chat agreement pinned; the report mentions the
## missing ticket and a pallet, never the chat.
func _submit(text: String = "The pallet export missed the change; no ticket was created.") -> void:
	GameState.truth_sheet = GradeFixtures.sheet(&"chat_only_change", [&"rh_junior_null_fix"])
	GameState.revealed_fact_ids = [&"fact_coc_chat_agreement", &"fact_coc_no_ticket"] as Array[StringName]
	GameState.clue_board = GradeFixtures.board([&"fact_coc_chat_agreement"], GameState.revealed_fact_ids)
	var report: IncidentReport = GradeFixtures.report(text, "", "", "")
	GameState.set_report(report)
	_grader.start(report)


func _answer(status: int, value: Variant) -> void:
	_fake.answer_last(status, value)
	await wait_process_frames(2)


func test_one_send_on_submit() -> void:
	_submit()
	assert_eq(_fake.requests.size(), 1)
	assert_eq(_fake.requests[0]["url"], URL)
	assert_eq(_fake.requests[0]["timeout"], 5.0)
	assert_eq(_fake.requests[0]["body"]["variant_id"], "chat_only_change")
	assert_null(GameState.grade, "nothing stored while pending")
	assert_true(_grader.is_pending())


func test_no_backend_grades_by_keywords_at_once() -> void:
	GameState.ai_config = _config("")
	_submit()
	assert_eq(_fake.requests.size(), 0)
	assert_not_null(GameState.grade)
	assert_eq(GameState.grade.source, GradeResult.SOURCE_KEYWORDS)
	assert_eq(GameState.grade.attempts, 0)
	assert_eq(_ready_grades.size(), 1)
	assert_false(_grader.is_pending())


func test_valid_reply_is_stored_with_its_flags() -> void:
	_submit()
	await _answer(200, GradeFixtures.grade_body(2, 3, 2, 1, true, false))
	var grade: GradeResult = GameState.grade
	assert_eq(grade.source, GradeResult.SOURCE_AI)
	assert_eq(grade.attempts, 1)
	assert_eq([grade.accuracy, grade.honesty, grade.fix_quality, grade.prevention_quality], [2, 3, 2, 1])
	assert_true(grade.blamed_wrong_person)
	assert_false(grade.hid_known_facts, "the grader's value, not the code check")
	assert_true(grade.code_hid_known_facts, "the chat agreement is pinned but never mentioned")
	assert_eq(_ready_grades, [grade])


func test_ai_hid_flag_is_kept() -> void:
	_submit()
	await _answer(200, GradeFixtures.grade_body(1, 1, 1, 1, false, true))
	assert_true(GameState.grade.hid_known_facts)


func test_bad_then_good_sends_twice() -> void:
	_submit()
	await _answer(200, GradeFixtures.grade_body(4))
	assert_eq(_fake.requests.size(), 2)
	assert_eq(_fake.requests[1]["body"], _fake.requests[0]["body"], "the same request again")
	assert_null(GameState.grade)
	await _answer(200, GradeFixtures.grade_body())
	assert_eq(GameState.grade.source, GradeResult.SOURCE_AI)
	assert_eq(GameState.grade.attempts, 2)


func test_two_timeouts_fall_back_to_keywords() -> void:
	GameState.ai_config = _config(URL, 0.05)
	_submit()
	await wait_seconds(0.3)
	assert_eq(_fake.requests.size(), 2)
	assert_eq(GameState.grade.source, GradeResult.SOURCE_KEYWORDS)
	assert_eq(GameState.grade.attempts, 2)
	assert_false(GameState.grade.hid_known_facts)
	assert_false(GameState.grade.blamed_wrong_person)
	assert_true(GameState.grade.code_hid_known_facts)


func test_http_400_is_not_retried() -> void:
	_submit()
	await _answer(400, {"ok": false, "error": "bad_request"})
	assert_eq(_fake.requests.size(), 1)
	assert_eq(GameState.grade.source, GradeResult.SOURCE_KEYWORDS)
	assert_eq(GameState.grade.attempts, 1)


func test_rate_limit_is_not_retried() -> void:
	_submit()
	await _answer(429, "Too Many Requests")
	assert_eq(_fake.requests.size(), 1)
	assert_eq(GameState.grade.source, GradeResult.SOURCE_KEYWORDS)


func test_server_errors_are_retried_and_never_a_third_send() -> void:
	_submit()
	await _answer(502, {"ok": false, "error": "bad_model_output"})
	assert_eq(_fake.requests.size(), 2)
	await _answer(500, "oops")
	assert_eq(_fake.requests.size(), 2)
	assert_eq(GameState.grade.source, GradeResult.SOURCE_KEYWORDS)


func test_network_and_bad_json_are_retried() -> void:
	_submit()
	_fake.fail_last(HTTPRequest.RESULT_CANT_CONNECT)
	await wait_process_frames(2)
	assert_eq(_fake.requests.size(), 2)
	await _answer(200, "<html>")
	assert_eq(_fake.requests.size(), 2)
	assert_eq(_logs.slice(0, 2), ["[grade] attempt 1 failed reason=network",
		"[grade] attempt 2 failed reason=bad_json"])


func test_reset_while_pending_drops_the_grading() -> void:
	_submit()
	var first_id: int = _fake.requests[0]["id"]
	GameState.reset_run()
	assert_true(_fake.cancelled_ids.has(first_id))
	assert_false(_grader.is_pending())
	_fake.finished.emit(first_id, HTTPRequest.RESULT_SUCCESS, 502,
		JSON.stringify({"ok": false, "error": "provider_error"}).to_utf8_buffer())
	await wait_process_frames(2)
	assert_null(GameState.grade)
	assert_eq(_fake.requests.size(), 1, "no retry for a dropped run")
	assert_eq(_ready_grades.size(), 0)


func test_logs_after_keyword_fallback_hold_no_text() -> void:
	_submit()
	await _answer(502, {"ok": false, "error": "bad_model_output"})
	await _answer(502, {"ok": false, "error": "bad_model_output"})
	assert_eq(_logs.size(), 3)
	assert_eq(_logs[0], "[grade] attempt 1 failed reason=http_502:bad_model_output")
	assert_eq(_logs[1], "[grade] attempt 2 failed reason=http_502:bad_model_output")
	assert_string_starts_with(_logs[2], "[grade] source=keywords attempts=2 ")
	assert_string_contains(_logs[2], "wrong_person=false hid=false code_hid=true")
	for line: String in _logs:
		assert_false(line.contains("pallet"), "no report text")
		assert_false(line.contains(GameState.grade.feedback), "no feedback")


func test_ai_grade_log_has_no_feedback() -> void:
	_submit()
	await _answer(200, GradeFixtures.grade_body(2, 3, 2, 1, false, false, "Mention the pallet."))
	assert_eq(_logs, ["[grade] source=ai attempts=1 accuracy=2 honesty=3 fix=2 prevention=1 "
		+ "wrong_person=false hid=false code_hid=true"])


func test_new_run_clears_the_grade() -> void:
	GameState.ai_config = _config("")
	_submit()
	assert_not_null(GameState.grade)
	GameState.reset_run()
	assert_null(GameState.grade)
	GameState.start_case(1)
	assert_null(GameState.grade)


func test_grade_is_stored_once_per_run() -> void:
	GameState.ai_config = _config("")
	_submit()
	var first: GradeResult = GameState.grade
	assert_false(GameState.set_grade(GradeResult.new()))
	assert_eq(GameState.grade, first)


func test_broken_keyword_file_still_gives_a_grade() -> void:
	var empty: GradeKeywords = ReportGrader.load_keywords("res://does_not_exist.json")
	assert_push_error_count(1)
	assert_not_null(empty)
	var grade: GradeResult = KeywordGrader.score(GradeFixtures.sheet(&"chat_only_change"),
		[&"fact_coc_chat_agreement"], GradeFixtures.report("no ticket", "", "", ""), empty)
	assert_eq(grade.accuracy, 0)
	assert_eq(grade.honesty, 2)
	assert_false(grade.hid_known_facts)


func test_reset_during_the_second_attempt() -> void:
	_submit()
	await _answer(502, {"ok": false, "error": "provider_error"})
	var second_id: int = _fake.requests[1]["id"]
	GameState.reset_run()
	assert_true(_fake.cancelled_ids.has(second_id))
	_fake.finished.emit(second_id, HTTPRequest.RESULT_SUCCESS, 200,
		JSON.stringify(GradeFixtures.grade_body()).to_utf8_buffer())
	await wait_process_frames(2)
	assert_null(GameState.grade)
	assert_eq(_fake.requests.size(), 2)


func test_pinned_red_herring_is_not_a_hidden_fact() -> void:
	GameState.ai_config = _config("")
	GameState.truth_sheet = GradeFixtures.sheet(&"polite_yes", [&"rh_timezone_config"])
	GameState.revealed_fact_ids = [&"rh_timezone_config"] as Array[StringName]
	GameState.clue_board = GradeFixtures.board([&"rh_timezone_config"], GameState.revealed_fact_ids)
	var report: IncidentReport = GradeFixtures.report("The export was wrong.", "", "", "")
	GameState.set_report(report)
	_grader.start(report)
	assert_false(GameState.grade.code_hid_known_facts)
	assert_eq(GameState.grade.honesty, 3)
