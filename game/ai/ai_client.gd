extends Node
## Autoload "AIClient": transport only (specs/npc-ai-reply). Sends one request, enforces
## the timeout and reports a result by signal. It never reads GameState or the clock;
## the dialogue panel owns the ask, the pause and the fallback.

## Emitted once per request that was not cancelled, always after send_npc_reply returned.
signal npc_reply_finished(request_id: int, result: NpcReplyResult)

var _transport: AITransport = null
var _next_id: int = 1
## Requests still waiting for a result; used as a set.
var _pending: Dictionary[int, bool] = {}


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
	var request_id: int = _next_id
	_next_id += 1
	_pending[request_id] = true
	_transport.post_json(request_id, url, JSON.stringify(body), timeout_seconds)
	get_tree().create_timer(timeout_seconds, true, false, true).timeout.connect(
		_on_timeout.bind(request_id))
	return request_id


## The caller no longer wants this result (panel closed, run reset).
func cancel(request_id: int) -> void:
	if _pending.erase(request_id):
		_transport.cancel(request_id)


func _on_transport_finished(request_id: int, result: int, status: int, body: PackedByteArray) -> void:
	_finish.call_deferred(request_id, NpcReplyResult.from_response(result, status, body))


func _on_timeout(request_id: int) -> void:
	if _pending.has(request_id):
		_transport.cancel(request_id)
		_finish.call_deferred(request_id, NpcReplyResult.failure("timeout"))


## Deferred so a result never arrives inside send_npc_reply, before the caller has the id.
func _finish(request_id: int, result: NpcReplyResult) -> void:
	if not _pending.erase(request_id):
		return
	npc_reply_finished.emit(request_id, result)
