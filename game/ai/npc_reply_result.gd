class_name NpcReplyResult
extends RefCounted
## Outcome of one POST /npc-reply: a raw reply to check, or a short error code that is
## safe to log (specs/npc-ai-reply).

## Error codes the ai-backend spec defines. Any other server string is logged as
## unknown_error, so logs never carry arbitrary server text.
const SERVER_CODES: Array[String] = [
	"method_not_allowed", "forbidden_origin", "too_large", "bad_json", "bad_request",
	"unknown_id", "not_configured", "bad_model_output", "provider_error", "timeout",
	"internal_error",
]

var ok: bool = false
## The backend's `reply` object, unchecked. NpcReplyCheck decides if it can be shown.
var reply: Dictionary = {}
var error: String = ""


static func success(raw_reply: Dictionary) -> NpcReplyResult:
	var result: NpcReplyResult = NpcReplyResult.new()
	result.ok = true
	result.reply = raw_reply
	return result


static func failure(code: String) -> NpcReplyResult:
	var result: NpcReplyResult = NpcReplyResult.new()
	result.error = code
	return result


## `result` is an HTTPRequest.Result value; `status` the HTTP status code.
static func from_response(result: int, status: int, body: PackedByteArray) -> NpcReplyResult:
	if result == HTTPRequest.RESULT_TIMEOUT:
		return failure("timeout")
	if result != HTTPRequest.RESULT_SUCCESS:
		return failure("network")
	if status != 200:
		return failure("http_%d" % status)
	var json: JSON = JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return failure("bad_json")
	var data: Dictionary = json.data
	if data.get("ok") == true:
		var raw: Variant = data.get("reply")
		return success(raw if typeof(raw) == TYPE_DICTIONARY else {})
	var code: Variant = data.get("error")
	return failure(code if typeof(code) == TYPE_STRING and SERVER_CODES.has(code) else "unknown_error")
