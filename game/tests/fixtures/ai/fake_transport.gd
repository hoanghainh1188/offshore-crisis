class_name FakeTransport
extends AITransport
## Test transport: records each request and answers only when a test tells it to.

## Each entry: {id, url, body (parsed Dictionary), timeout}.
var requests: Array[Dictionary] = []
var cancelled_ids: Array[int] = []


func post_json(request_id: int, url: String, body: String, timeout_seconds: float) -> void:
	requests.append({"id": request_id, "url": url, "body": JSON.parse_string(body), "timeout": timeout_seconds})


func cancel(request_id: int) -> void:
	cancelled_ids.append(request_id)


## Answers the latest request with a status and a JSON-encodable value or raw text.
func answer_last(status: int, value: Variant) -> void:
	var raw: String = value if typeof(value) == TYPE_STRING else JSON.stringify(value)
	finished.emit(requests[-1]["id"], HTTPRequest.RESULT_SUCCESS, status, raw.to_utf8_buffer())


func fail_last(result: int) -> void:
	finished.emit(requests[-1]["id"], result, 0, PackedByteArray())


## A valid backend success body.
static func ok_body(line: String, ids: Array) -> Dictionary:
	return {"ok": true, "reply": {"line": line, "revealed_fact_ids": ids}}
