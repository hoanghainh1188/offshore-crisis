extends Node
## Autoload "AIClient": transport only (specs/npc-ai-reply, specs/report-grading). Sends
## one request, enforces the timeout and reports a result by signal. It never reads
## GameState or the clock; the dialogue panel and ReportGrader own their flows.

## Emitted once per NPC request that was not cancelled, always after send_npc_reply returned.
signal npc_reply_finished(request_id: int, result: NpcReplyResult)
## Emitted once per grade request that was not cancelled, always after send_grade_report
## returned. ReportGrader checks the response itself.
signal grade_report_finished(request_id: int, response: AIResponse)

enum Kind { NPC_REPLY, GRADE_REPORT }

var _transport: AITransport = null
var _next_id: int = 1
## Requests still waiting for a result -> what they are for.
var _pending: Dictionary[int, Kind] = {}


func _ready() -> void:
	if _transport == null:
		set_transport(HttpTransport.new())


## Tests pass a fake transport. The client owns the node.
func set_transport(transport: AITransport) -> void:
	if _transport != null:
		_transport.finished.disconnect(_on_transport_finished)
		_transport.queue_free()
	_transport = transport
	_transport.finished.connect(_on_transport_finished)
	add_child(_transport)


## Returns the request id that the result will carry.
func send_npc_reply(url: String, body: Dictionary, timeout_seconds: float) -> int:
	return _send(Kind.NPC_REPLY, url, body, timeout_seconds)


## Returns the request id that grade_report_finished will carry.
func send_grade_report(url: String, body: Dictionary, timeout_seconds: float) -> int:
	return _send(Kind.GRADE_REPORT, url, body, timeout_seconds)


## The caller no longer wants this result (panel closed, run reset).
func cancel(request_id: int) -> void:
	if _pending.erase(request_id):
		_transport.cancel(request_id)


func _send(kind: Kind, url: String, body: Dictionary, timeout_seconds: float) -> int:
	var request_id: int = _next_id
	_next_id += 1
	_pending[request_id] = kind
	_transport.post_json(request_id, url, JSON.stringify(body), timeout_seconds)
	get_tree().create_timer(timeout_seconds, true, false, true).timeout.connect(
		_on_timeout.bind(request_id))
	return request_id


func _on_transport_finished(request_id: int, result: int, status: int, body: PackedByteArray) -> void:
	_finish.call_deferred(request_id, AIResponse.from_response(result, status, body))


func _on_timeout(request_id: int) -> void:
	if _pending.has(request_id):
		_transport.cancel(request_id)
		_finish.call_deferred(request_id, AIResponse.failure("timeout"))


## Deferred so a result never arrives inside a send, before the caller has the id.
func _finish(request_id: int, response: AIResponse) -> void:
	if not _pending.has(request_id):
		return
	var kind: Kind = _pending[request_id]
	_pending.erase(request_id)
	if kind == Kind.GRADE_REPORT:
		grade_report_finished.emit(request_id, response)
	else:
		npc_reply_finished.emit(request_id, NpcReplyResult.from_ai_response(response))
