# Spec Delta

## Purpose

A small server the game calls for AI features, so model API keys never reach the game or
the repo, and every AI reply is checked before the game sees it.

## ADDED Requirements

### Requirement: NPC reply endpoint
The backend SHALL expose `POST /npc-reply`. A valid request SHALL get HTTP 200 with
`{ "ok": true, "reply": { "line", "revealed_fact_ids", "tone" } }`, where `line` is a
non-empty string of at most 300 characters, `revealed_fact_ids` is an array of strings,
and `tone` is a string.

#### Scenario: Valid request
- **WHEN** the game posts a valid NPC reply request and the model answers in the expected
  shape
- **THEN** the response is HTTP 200 with `ok: true` and a `reply` with `line`,
  `revealed_fact_ids` and `tone`

#### Scenario: Wrong method
- **WHEN** a client sends `GET /npc-reply`
- **THEN** the response is HTTP 405 with `ok: false` and no model call is made

### Requirement: Request is validated before any model call
The backend SHALL reject a request with HTTP 400 and `{ "ok": false, "error": "<code>" }`
when the body is not JSON, is larger than 8 KB, misses a required field (NPC name, role,
attitude, question text, knowledge slice, history), has more than 6 history turns, or has
more than 3 facts in the knowledge slice. No model call SHALL be made for a rejected
request.

#### Scenario: Missing question
- **WHEN** the request has no question text
- **THEN** the response is HTTP 400 with `ok: false` and no model call is made

#### Scenario: Body too large
- **WHEN** the request body is larger than 8 KB
- **THEN** the response is HTTP 400 (or 413) with `ok: false` and no model call is made

#### Scenario: Too much history
- **WHEN** the request has 7 history turns
- **THEN** the response is HTTP 400 with `ok: false`

### Requirement: Reply is validated and filtered
The backend SHALL parse the model output as JSON and check it against the reply shape. It
SHALL drop every id in `revealed_fact_ids` that is not in the request's knowledge slice.
When the output is not valid JSON or does not fit the shape, the backend SHALL answer HTTP
502 with `ok: false` and error `bad_model_output`.

#### Scenario: Model invents a fact id
- **WHEN** the knowledge slice holds only `fact_a` and the model returns
  `revealed_fact_ids: ["fact_a", "fact_root_cause"]`
- **THEN** the reply has `revealed_fact_ids: ["fact_a"]`

#### Scenario: Model returns prose instead of JSON
- **WHEN** the model output is not valid JSON
- **THEN** the response is HTTP 502 with `ok: false` and error `bad_model_output`

### Requirement: Provider failures do not leak
When the model provider fails, times out (default 7 seconds, from an env var), or is not
configured, the backend SHALL answer with a 5xx status, `ok: false` and a short error code
(`provider_error`, `timeout` or `not_configured`). The response SHALL NOT contain the
provider's error text, the API key, the prompt, or a stack trace.

#### Scenario: No API key on the server
- **WHEN** the API key env var is empty and a valid request arrives
- **THEN** the response is HTTP 503 with `ok: false` and error `not_configured`

#### Scenario: Provider error
- **WHEN** the provider returns an error
- **THEN** the response is HTTP 502 with error `provider_error` and the body does not
  include the provider's message

### Requirement: Secrets live only in server environment variables
The model API key and model name SHALL be read only from server environment variables.
No key SHALL be committed to the repo, sent to the game, or written to logs. `.env.example`
SHALL list every backend variable with an empty or safe example value.

#### Scenario: Example env file
- **WHEN** a developer opens `.env.example`
- **THEN** it lists the API key, model, allowed origins and timeout variables, and the API
  key value is empty

#### Scenario: Logs
- **WHEN** a request fails with `provider_error`
- **THEN** the server log line holds the error code and request duration but not the API
  key or the full prompt

### Requirement: Only allowed origins
The backend SHALL answer CORS preflight (`OPTIONS`) requests and SHALL allow browser
requests only from origins listed in an env var. A browser request from another origin
SHALL get HTTP 403 and no model call.

#### Scenario: Allowed origin preflight
- **WHEN** a browser sends `OPTIONS /npc-reply` from an allowed origin
- **THEN** the response allows `POST` with `Content-Type` from that origin

#### Scenario: Other origin
- **WHEN** a request comes with an `Origin` header that is not in the allowed list
- **THEN** the response is HTTP 403 with `ok: false` and no model call is made

### Requirement: Model output is bounded
Each model call SHALL use a max output token cap (default 200) and a single attempt with
no automatic retry, so one game question costs at most one model call.

#### Scenario: One call per request
- **WHEN** the model returns invalid output for a request
- **THEN** the backend makes no second model call for that request

### Requirement: Versioned prompt with a test set
The NPC reply prompt SHALL live in `prompts/npc-reply/v<N>/` as files, and the backend
SHALL load the version named in its config. Each version SHALL have a test set of at least
8 cases covering every attitude in the case template, a held fact, no held fact, and a
question that tempts the NPC to name the root cause. Each case SHALL state checks on the
output: valid shape, reveals only from the slice, at most 2 sentences, and banned phrases.

#### Scenario: Offline test run
- **WHEN** a developer runs the backend test command without an API key
- **THEN** the endpoint tests run against a fake model and pass, and every prompt test case
  file parses and refers only to fact ids in its own slice

#### Scenario: Live prompt check
- **WHEN** a developer runs the live prompt check with an API key set locally
- **THEN** each test case is sent to the real model once and a pass/fail line is printed
  per case
