class_name NpcReplyResult
extends RefCounted
## Outcome of one POST /npc-reply: a raw reply to check, or a short error code that is
## safe to log (specs/npc-ai-reply).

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
	return from_ai_response(AIResponse.from_response(result, status, body))


static func from_ai_response(response: AIResponse) -> NpcReplyResult:
	if not response.ok:
		return failure(response.error)
	var raw: Variant = response.data.get("reply")
	return success(raw if typeof(raw) == TYPE_DICTIONARY else {})
