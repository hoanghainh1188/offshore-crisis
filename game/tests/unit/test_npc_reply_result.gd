extends GutTest
## Mapping of an HTTP response to a reply or an error code (specs/npc-ai-reply).


func _body(value: Variant) -> PackedByteArray:
	return JSON.stringify(value).to_utf8_buffer()


func _map(result: int, status: int, body: PackedByteArray) -> NpcReplyResult:
	return NpcReplyResult.from_response(result, status, body)


func test_valid_reply() -> void:
	var reply: Dictionary = {"line": "Fine.", "revealed_fact_ids": ["fact_a"]}
	var mapped: NpcReplyResult = _map(HTTPRequest.RESULT_SUCCESS, 200, _body({"ok": true, "reply": reply}))
	assert_true(mapped.ok)
	assert_eq(mapped.reply, reply)
	assert_eq(mapped.error, "")


func test_non_200_keeps_the_backend_code() -> void:
	var mapped: NpcReplyResult = _map(HTTPRequest.RESULT_SUCCESS, 503, _body({"ok": false, "error": "not_configured"}))
	assert_false(mapped.ok)
	assert_eq(mapped.error, "http_503:not_configured")


func test_model_output_and_provider_failures_are_told_apart() -> void:
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 502, _body({"ok": false, "error": "bad_model_output"})).error,
		"http_502:bad_model_output")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 502, _body({"ok": false, "error": "provider_error"})).error,
		"http_502:provider_error")


func test_non_200_without_a_known_code() -> void:
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 504, "<html>gateway</html>".to_utf8_buffer()).error, "http_504")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 504, _body({"ok": false, "error": "rm -rf"})).error, "http_504")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 504, PackedByteArray()).error, "http_504")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 500, _body([1])).error, "http_500")


func test_body_not_json() -> void:
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 200, "<html>".to_utf8_buffer()).error, "bad_json")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 200, _body([1, 2])).error, "bad_json")


func test_known_server_code() -> void:
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 200, _body({"ok": false, "error": "bad_model_output"})).error,
		"bad_model_output")


func test_unknown_or_long_server_code() -> void:
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 200, _body({"ok": false, "error": "rm -rf"})).error, "unknown_error")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 200, _body({"ok": false, "error": "x".repeat(5000)})).error,
		"unknown_error")
	assert_eq(_map(HTTPRequest.RESULT_SUCCESS, 200, _body({"ok": false, "error": 42})).error, "unknown_error")


func test_ok_without_a_reply_object_fails_the_check_later() -> void:
	var mapped: NpcReplyResult = _map(HTTPRequest.RESULT_SUCCESS, 200, _body({"ok": true, "reply": "hi"}))
	assert_true(mapped.ok)
	assert_eq(mapped.reply, {})


func test_transport_results() -> void:
	assert_eq(_map(HTTPRequest.RESULT_TIMEOUT, 0, PackedByteArray()).error, "timeout")
	assert_eq(_map(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray()).error, "network")
	assert_eq(_map(HTTPRequest.RESULT_CANT_RESOLVE, 0, PackedByteArray()).error, "network")
	assert_eq(_map(HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, 0, PackedByteArray()).error, "network")
