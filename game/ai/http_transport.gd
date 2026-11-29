class_name HttpTransport
extends AITransport
## Real transport: one HTTPRequest per request. On the web build HTTPRequest uses the
## browser's fetch, which adds the Origin header the backend requires.

## HTTPRequest's own timeout is a backstop; AIClient's timer normally fires first.
const BACKSTOP_SECONDS: float = 1.0
## A valid reply is under 1 KB; anything far bigger is not worth parsing.
const MAX_BODY_BYTES: int = 16 * 1024

var _requests: Dictionary[int, HTTPRequest] = {}


func post_json(request_id: int, url: String, body: String, timeout_seconds: float) -> void:
	var request: HTTPRequest = HTTPRequest.new()
	request.timeout = timeout_seconds + BACKSTOP_SECONDS
	request.body_size_limit = MAX_BODY_BYTES
	add_child(request)
	_requests[request_id] = request
	request.request_completed.connect(_on_completed.bind(request_id, request))
	var err: Error = request.request(url, PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST, body)
	if err != OK:
		_requests.erase(request_id)
		request.queue_free()
		finished.emit.call_deferred(request_id, HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray())


func _on_completed(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray,
		request_id: int, request: HTTPRequest) -> void:
	_requests.erase(request_id)
	request.queue_free()
	finished.emit(request_id, result, status, body)


func cancel(request_id: int) -> void:
	var request: HTTPRequest = _requests.get(request_id)
	if request == null:
		return
	_requests.erase(request_id)
	request.cancel_request()
	request.queue_free()
