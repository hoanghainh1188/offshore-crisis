extends GutTest
## AIClient transport layer (specs/npc-ai-reply): ids, results, timeout.

const URL: String = "http://backend.test/npc-reply"

var _client: Node
var _fake: FakeTransport
var _results: Array[Array] = []


func before_each() -> void:
	_results = []
	_client = (load("res://ai/ai_client.gd") as GDScript).new()
	add_child_autofree(_client)
	_fake = FakeTransport.new()
	_client.set_transport(_fake)
	_client.npc_reply_finished.connect(func(id: int, result: NpcReplyResult) -> void: _results.append([id, result]))


func test_ids_are_unique_and_requests_are_recorded() -> void:
	var first: int = _client.send_npc_reply(URL, {"a": "1"}, 5.0)
	var second: int = _client.send_npc_reply(URL, {"a": "2"}, 5.0)
	assert_ne(first, second)
	assert_eq(_fake.requests.size(), 2)
	assert_eq(_fake.requests[0]["url"], URL)
	assert_eq(_fake.requests[1]["body"], {"a": "2"})


func test_success_carries_its_id() -> void:
	var id: int = _client.send_npc_reply(URL, {}, 5.0)
	_fake.answer_last(200, FakeTransport.ok_body("Fine.", []))
	await wait_process_frames(1)
	assert_eq(_results.size(), 1)
	assert_eq(_results[0][0], id)
	assert_true((_results[0][1] as NpcReplyResult).ok)


func test_error_codes() -> void:
	_client.send_npc_reply(URL, {}, 5.0)
	_fake.answer_last(503, {"ok": false, "error": "not_configured"})
	_client.send_npc_reply(URL, {}, 5.0)
	_fake.answer_last(200, "not json")
	_client.send_npc_reply(URL, {}, 5.0)
	_fake.answer_last(200, {"ok": false, "error": "unknown_id"})
	_client.send_npc_reply(URL, {}, 5.0)
	_fake.fail_last(HTTPRequest.RESULT_CANT_CONNECT)
	await wait_process_frames(1)
	var codes: Array = _results.map(func(entry: Array) -> String: return (entry[1] as NpcReplyResult).error)
	assert_eq(codes, ["http_503:not_configured", "bad_json", "unknown_id", "network"])


func test_timeout_then_late_answer_emits_nothing_more() -> void:
	_client.send_npc_reply(URL, {}, 0.05)
	await wait_seconds(0.2)
	assert_eq(_results.size(), 1)
	assert_eq((_results[0][1] as NpcReplyResult).error, "timeout")
	assert_eq(_fake.cancelled_ids.size(), 1, "timed-out request is dropped")
	_fake.answer_last(200, FakeTransport.ok_body("Late.", []))
	await wait_process_frames(2)
	assert_eq(_results.size(), 1)


func test_result_is_never_emitted_during_send() -> void:
	# The caller stores the id after send returns, so results always arrive later.
	_client.send_npc_reply(URL, {}, 5.0)
	_fake.answer_last(200, FakeTransport.ok_body("Fine.", []))
	assert_eq(_results.size(), 0)
	await wait_process_frames(1)
	assert_eq(_results.size(), 1)


func test_cancelled_request_emits_nothing() -> void:
	var id: int = _client.send_npc_reply(URL, {}, 5.0)
	_client.cancel(id)
	assert_eq(_fake.cancelled_ids, [id], "the transport drops the request")
	_fake.answer_last(200, FakeTransport.ok_body("Fine.", []))
	await wait_process_frames(2)
	assert_eq(_results.size(), 0)


func _grade_results() -> Array[Array]:
	var results: Array[Array] = []
	_client.grade_report_finished.connect(
		func(id: int, response: AIResponse) -> void: results.append([id, response]))
	return results


func test_grade_result_arrives_by_its_own_signal() -> void:
	var grades: Array[Array] = _grade_results()
	var id: int = _client.send_grade_report("http://backend.test/grade-report", {"a": 1}, 5.0)
	assert_eq(_fake.requests[-1]["url"], "http://backend.test/grade-report")
	assert_eq(_fake.requests[-1]["timeout"], 5.0)
	_fake.answer_last(200, GradeFixtures.grade_body())
	assert_eq(grades.size(), 0, "never during the call")
	await wait_process_frames(1)
	assert_eq(grades.size(), 1)
	assert_eq(grades[0][0], id)
	assert_true((grades[0][1] as AIResponse).ok)
	assert_eq(_results.size(), 0, "no NPC reply signal for a grade")


func test_grade_error_keeps_the_backend_code() -> void:
	var grades: Array[Array] = _grade_results()
	_client.send_grade_report(URL, {}, 5.0)
	_fake.answer_last(502, {"ok": false, "error": "bad_model_output"})
	await wait_process_frames(1)
	assert_eq((grades[0][1] as AIResponse).error, "http_502:bad_model_output")


func test_grade_timeout() -> void:
	var grades: Array[Array] = _grade_results()
	_client.send_grade_report(URL, {}, 0.05)
	await wait_seconds(0.2)
	assert_eq(grades.size(), 1)
	assert_eq((grades[0][1] as AIResponse).error, "timeout")
	assert_eq(_fake.cancelled_ids.size(), 1)


func test_cancelled_grade_emits_nothing() -> void:
	var grades: Array[Array] = _grade_results()
	var id: int = _client.send_grade_report(URL, {}, 5.0)
	_client.cancel(id)
	_fake.answer_last(200, GradeFixtures.grade_body())
	await wait_process_frames(2)
	assert_eq(grades.size(), 0)
