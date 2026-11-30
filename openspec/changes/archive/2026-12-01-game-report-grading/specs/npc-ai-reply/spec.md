## MODIFIED Requirements

### Requirement: Fallback on any failure
The game SHALL show the pre-written answer when the request fails for any reason: network
error, timeout, non-200 status, body that is not JSON, `ok: false`, or a failed reply
check. Each fallback SHALL log one line `[ai] fallback <npc_id> <question_id>
reason=<code>`, without the reply text or request body. A non-200 reply with a known
backend `error` code SHALL log `http_<status>:<error>`, any other non-200 reply
`http_<status>`; an unknown error string at 200 SHALL log `unknown_error`.

#### Scenario: Backend returns 503
- **WHEN** the backend answers HTTP 503 with body `{"ok":false,"error":"not_configured"}`
- **THEN** the pre-written answer is shown and `[ai] fallback linh <question_id>
  reason=http_503:not_configured` is logged

#### Scenario: Model output and provider failures are told apart
- **WHEN** the backend answers HTTP 502 with error `bad_model_output`, and another time
  HTTP 502 with error `provider_error`
- **THEN** the logged reasons are `http_502:bad_model_output` and
  `http_502:provider_error`

#### Scenario: Non-200 without a known code
- **WHEN** the backend answers HTTP 504 with a body that is not JSON, or with an error
  string the game does not know
- **THEN** the logged reason is `http_504`

#### Scenario: Unknown server error code
- **WHEN** the backend answers `ok: false` with an error string the game does not know
- **THEN** the pre-written answer is shown and the logged reason is `unknown_error`

#### Scenario: Body is not JSON
- **WHEN** the backend answers 200 with a body that is not JSON
- **THEN** the pre-written answer is shown and the logged reason is `bad_json`
