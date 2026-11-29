class_name AITransport
extends Node
## Sends one JSON POST and reports the raw outcome. AIClient owns ids and the timeout;
## tests swap in a fake so no test needs the network.

## `result` is an HTTPRequest.Result value.
@warning_ignore("unused_signal")
signal finished(request_id: int, result: int, status: int, body: PackedByteArray)


func post_json(_request_id: int, _url: String, _body: String, _timeout_seconds: float) -> void:
	push_error("AITransport.post_json is abstract")


## Stops a request nobody waits for any more, so it holds no connection. No finished
## signal follows.
func cancel(_request_id: int) -> void:
	pass
