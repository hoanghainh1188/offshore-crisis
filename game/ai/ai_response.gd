class_name AIResponse
extends RefCounted
## One backend response mapped to its JSON body or a short error code that is safe to log.
## Shared by NPC replies and grading (specs/npc-ai-reply "Fallback on any failure",
## specs/report-grading), so both log the same detail.

## Error codes the ai-backend spec defines. Any other server string is never logged as is.
const SERVER_CODES: Array[String] = [
	"method_not_allowed", "forbidden_origin", "too_large", "bad_json", "bad_request",
	"unknown_id", "not_configured", "bad_model_output", "provider_error", "timeout",
	"internal_error",
]

var ok: bool = false
## The whole JSON body of an `ok: true` response, unchecked.
var data: Dictionary = {}
## "network", "timeout", "bad_json", "unknown_error", a server code, or a non-200 status as
## "http_<status>" / "http_<status>:<server code>".
var error: String = ""


static func failure(code: String) -> AIResponse:
	var response: AIResponse = AIResponse.new()
	response.error = code
	return response


## `result` is an HTTPRequest.Result value; `status` the HTTP status code.
static func from_response(result: int, status: int, body: PackedByteArray) -> AIResponse:
	if result == HTTPRequest.RESULT_TIMEOUT:
		return failure("timeout")
	if result != HTTPRequest.RESULT_SUCCESS:
		return failure("network")
	var json: JSON = JSON.new()
	var parsed: bool = json.parse(body.get_string_from_utf8()) == OK \
		and typeof(json.data) == TYPE_DICTIONARY
	var raw: Dictionary = json.data if parsed else {}
	# A non-200 body is still read, so "bad_model_output" and "provider_error" stay apart (#36).
	if status != 200:
		var code: String = _known_code(raw.get("error"))
		return failure("http_%d" % status if code.is_empty() else "http_%d:%s" % [status, code])
	if not parsed:
		return failure("bad_json")
	if raw.get("ok") == true:
		var response: AIResponse = AIResponse.new()
		response.ok = true
		response.data = raw
		return response
	var server_code: String = _known_code(raw.get("error"))
	return failure("unknown_error" if server_code.is_empty() else server_code)


static func _known_code(value: Variant) -> String:
	return value if typeof(value) == TYPE_STRING and SERVER_CODES.has(value) else ""
