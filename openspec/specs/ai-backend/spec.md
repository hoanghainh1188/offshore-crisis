# ai-backend Specification

## Purpose

A small server the game calls for AI features, so model API keys never reach the game or
the repo, the endpoint can only rephrase content that exists in the game, and every AI
reply is checked before the game sees it.

## Requirements

### Requirement: NPC reply endpoint
The backend SHALL expose `POST /npc-reply`. A valid request SHALL get HTTP 200 with
`{ "ok": true, "reply": { "line", "revealed_fact_ids" } }`, where `line` is a non-empty
string of at most 300 characters and `revealed_fact_ids` is an array of strings. Every
error response SHALL be `{ "ok": false, "error": "<code>" }`.

#### Scenario: Valid request
- **WHEN** the game posts a valid NPC reply request and the model answers in the expected
  shape
- **THEN** the response is HTTP 200 with `ok: true` and a `reply` with `line` and
  `revealed_fact_ids`, and no other reply fields

#### Scenario: Wrong method
- **WHEN** a client sends `GET /npc-reply`
- **THEN** the response is HTTP 405 with `ok: false` and no model call is made

### Requirement: Request holds ids only
The request body SHALL be JSON with exactly these fields: `template_id`, `npc_id`,
`attitude`, `question_id`, `fact_id` (a string or `null`), and `history` (an array of at
most 3 `{ question_id, fact_id }` objects). No text from the request SHALL be put into the
prompt.

#### Scenario: Free text is rejected
- **WHEN** the request has an extra field `question_text` with any value
- **THEN** the response is HTTP 400 with `ok: false` and no model call is made

### Requirement: Malformed requests are rejected
The backend SHALL reject a request with HTTP 400 and no model call when the body is not
JSON, is larger than 2 KB, misses a field, has an extra field, or has more than 3 history
entries.

#### Scenario: Missing field
- **WHEN** the request has no `question_id`
- **THEN** the response is HTTP 400 with `ok: false` and no model call is made

#### Scenario: Body too large
- **WHEN** the request body is larger than 2 KB
- **THEN** the response is HTTP 400 (or 413) with `ok: false` and no model call is made

#### Scenario: Too much history
- **WHEN** the request has 4 history entries
- **THEN** the response is HTTP 400 with `ok: false` and no model call is made

### Requirement: Ids must exist and fit together
The backend SHALL reject a request with HTTP 400, error `unknown_id`, and no model call
when any of these holds:
- `template_id` is not a case template in its data;
- `npc_id` is not an NPC in that template;
- `attitude` is not in that NPC's attitude pool;
- `question_id` is not one of that NPC's questions;
- `fact_id` is not `null` and is not that question's fact;
- a history entry fails the same question and fact checks for that NPC.

#### Scenario: Unknown question
- **WHEN** the request has `npc_id: "linh"` and `question_id: "made_up_question"`
- **THEN** the response is HTTP 400 with error `unknown_id` and no model call is made

#### Scenario: Fact that does not belong to the question
- **WHEN** the request has `question_id: "linh_ticket_wording"` and
  `fact_id: "fact_coc_chat_agreement"`
- **THEN** the response is HTTP 400 with error `unknown_id` and no model call is made

#### Scenario: Attitude outside the pool
- **WHEN** the request has `npc_id: "minh"` and `attitude: "defensive"`
- **THEN** the response is HTTP 400 with error `unknown_id` and no model call is made

### Requirement: Backend picks the pre-written base line
For each request the backend SHALL pick `base_line`: the question's "holds" line for the
attitude when `fact_id` is set, otherwise its "does not hold" line for the attitude.

#### Scenario: Base line for a held fact
- **WHEN** the request is `linh`, `defensive`, `linh_ticket_wording`,
  `fact_id: "fact_lit_ticket_calendar"`
- **THEN** `base_line` is Linh's defensive "holds" line for that question

### Requirement: Prompt rephrases the base line
The prompt SHALL hold the NPC's name and role, the attitude, the question text,
`base_line`, the fact text only when `fact_id` is set, and each history entry's question
text and pre-written line. It SHALL NOT hold the root cause, the variant description, any
other fact, or other NPCs' attitudes. The system prompt SHALL tell the model to only
rephrase `base_line` in the given attitude, in at most 2 sentences, adding no new holders,
names, dates or numbers.

#### Scenario: Held fact
- **WHEN** the request is `linh`, `defensive`, `linh_ticket_wording`,
  `fact_id: "fact_lit_ticket_calendar"`
- **THEN** the prompt holds Linh's defensive "holds" line for that question and the text
  of `fact_lit_ticket_calendar`

#### Scenario: Not held
- **WHEN** the same request has `fact_id: null`
- **THEN** the prompt holds Linh's defensive "does not hold" line and no fact text

#### Scenario: No hidden truth in the prompt
- **WHEN** any prompt is built
- **THEN** it does not contain the case's variant ids or descriptions, nor the id or text
  of any fact other than the request's `fact_id`

### Requirement: Reply is validated against the expected reveal
The backend SHALL parse the model output as JSON and check it against the reply shape
(`line`, `revealed_fact_ids`). The tags SHALL equal the expected reveal: `[fact_id]` when
`fact_id` is set, otherwise `[]`. When the output is not valid JSON, does not fit the shape,
has a `line` that is empty or longer than 300 characters, or has any other tags, the
backend SHALL answer HTTP 502 with error `bad_model_output`.

#### Scenario: Model tags a fact it was not given
- **WHEN** `fact_id` is `fact_a` and the model returns
  `revealed_fact_ids: ["fact_a", "fact_root_cause"]`
- **THEN** the response is HTTP 502 with error `bad_model_output`

#### Scenario: Model forgets the held fact
- **WHEN** `fact_id` is set and the model returns `revealed_fact_ids: []`
- **THEN** the response is HTTP 502 with error `bad_model_output`

#### Scenario: Model returns prose instead of JSON
- **WHEN** the model output is not valid JSON
- **THEN** the response is HTTP 502 with error `bad_model_output`

### Requirement: Reply content adds no new information
After the tag check, the backend SHALL also reject the reply with HTTP 502 and error
`bad_model_output` when its `line` has more than 2 sentences, names an NPC from the case
template that is not named in `base_line` or the fact text, or contains a number that is
not in `base_line` or the fact text.

#### Scenario: Reply names a new person
- **WHEN** `base_line` names no one and the model's line says "Minh wrote that ticket"
- **THEN** the response is HTTP 502 with error `bad_model_output`

#### Scenario: Reply adds a number
- **WHEN** `base_line` mentions OC-142 and the model's line mentions OC-999
- **THEN** the response is HTTP 502 with error `bad_model_output`

#### Scenario: Reply is too long
- **WHEN** the model's line has 3 sentences
- **THEN** the response is HTTP 502 with error `bad_model_output`

### Requirement: Backend data stays in sync with the game
The backend SHALL read NPC, question, line and fact data only from files in `backend/data/`
that are copies of the game's dialogue and case template files. A sync script SHALL
refresh the copies, and the backend test command SHALL fail when any copy differs from its
source in `game/`.

#### Scenario: Game data changed without sync
- **WHEN** a line in `game/dialogue/dialogue_offline.json` changes and the sync script was
  not run
- **THEN** the backend test command fails and names the out-of-date file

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
- **THEN** it lists the API key, model, prompt version, allowed origins and timeout
  variables, and the API key value is empty

#### Scenario: Logs
- **WHEN** a request fails with `provider_error`
- **THEN** the server log line holds the error code and request duration but not the API
  key or the prompt

### Requirement: Only allowed origins
The backend SHALL answer CORS preflight (`OPTIONS`) requests from allowed origins. It SHALL
accept `POST` requests only when the `Origin` header is present and listed in an env var.
A request with no `Origin` header or another origin SHALL get HTTP 403 and no model call.

#### Scenario: Allowed origin preflight
- **WHEN** a browser sends `OPTIONS /npc-reply` from an allowed origin
- **THEN** the response allows `POST` with `Content-Type` from that origin

#### Scenario: Other origin
- **WHEN** a request comes with an `Origin` header that is not in the allowed list
- **THEN** the response is HTTP 403 with `ok: false` and no model call is made

#### Scenario: No origin
- **WHEN** a request comes with no `Origin` header (for example from a script)
- **THEN** the response is HTTP 403 with `ok: false` and no model call is made

### Requirement: Model output is bounded
Each model call SHALL use a max output token cap (default 200) and a single attempt with
no automatic retry, so one game question costs at most one model call.

#### Scenario: One call per request
- **WHEN** the model returns invalid output for a request
- **THEN** the backend makes no second model call for that request

### Requirement: Versioned prompt
The NPC reply prompt SHALL live in `prompts/npc-reply/v<N>/` as files, and the backend
SHALL load the version named in its config.

#### Scenario: Missing prompt version
- **WHEN** the config names a prompt version folder that does not exist
- **THEN** the backend test command fails with a message naming the missing version

### Requirement: Prompt test set
Each prompt version SHALL have at least 8 test cases, written as id requests. They SHALL
cover the five template attitudes (defensive, honest, nervous, protective, indirect), a
held fact, a not-held answer, and a question that tempts the NPC to name the root cause.
Each case SHALL check: valid shape with exact tags, at most 2 sentences, banned phrases,
and no NPC name, date or number that is not in `base_line` or the fact text.

#### Scenario: Offline test run
- **WHEN** a developer runs the backend test command without an API key
- **THEN** the endpoint tests run against a fake model and pass, and every prompt test case
  parses, uses only ids that exist in the backend data, and has its checks

#### Scenario: Live prompt check
- **WHEN** a developer runs the live prompt check with an API key set locally
- **THEN** each case is sent to the real model 3 times, a pass/fail line is printed per
  run, and a summary shows the pass rate per case, the overall fallback rate, and whether
  the pass threshold from the test set's config is met
