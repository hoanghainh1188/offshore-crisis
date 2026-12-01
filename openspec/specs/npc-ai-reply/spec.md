# npc-ai-reply Specification

## Purpose

Lets NPC answers be phrased by the AI backend while the game keeps full control of the
truth, the clock and the time cost, and falls back to the pre-written lines whenever the AI
is not available or not trustworthy.

## Requirements

### Requirement: When a request is sent
When the player asks a question for the first time in a run, `backend_url` in the AI data
file is set, and the run's call budget has calls left, the game SHALL send exactly one NPC
reply request. It SHALL NOT send a request for a re-asked question or when `backend_url` is
empty.

#### Scenario: First ask with backend configured
- **WHEN** `backend_url` is set, the budget has calls left, and the player asks Linh a new
  question
- **THEN** exactly one NPC reply request is sent

#### Scenario: Ask again
- **WHEN** the player asks a question they already asked in this run
- **THEN** no request is sent

#### Scenario: No backend configured
- **WHEN** `backend_url` is empty and the player asks a new question
- **THEN** no request is sent and the pre-written answer is shown at once

### Requirement: Request holds ids only
The request body SHALL be JSON with exactly `template_id`, `npc_id`, `attitude` (the NPC's
attitude this run), `question_id`, `fact_id` and `history`. `fact_id` SHALL be the
question's fact when this NPC holds it in the Truth Sheet, and `null` otherwise. The body
SHALL hold no question text, answer text, root cause or other fact id.

#### Scenario: NPC holds the fact
- **WHEN** the Truth Sheet gives `fact_lit_ticket_calendar` to `npc:linh` and the player
  asks Linh `linh_ticket_wording`
- **THEN** the request has `fact_id: "fact_lit_ticket_calendar"`

#### Scenario: NPC does not hold the fact
- **WHEN** the Truth Sheet gives `fact_lit_ticket_calendar` to `artifact:ticket` and the
  player asks Linh `linh_ticket_wording`
- **THEN** the request has `fact_id: null`

#### Scenario: No hidden truth in the request
- **WHEN** any NPC reply request is built
- **THEN** it contains no variant id, no text, and no fact id other than its own `fact_id`
  and its history entries' `fact_id`

### Requirement: Request history
`history` SHALL list the questions already asked to the same NPC in this run, oldest
first, at most the last 3, each as `{ question_id, fact_id }` with `fact_id` set by the
same holds rule.

#### Scenario: Earlier questions to the same NPC
- **WHEN** the player asked Linh four questions and Minh one question, then asks Linh a
  fifth question
- **THEN** `history` holds Linh's last three earlier questions and nothing about Minh

#### Scenario: First question to an NPC
- **WHEN** the player asks an NPC their first question
- **THEN** `history` is empty

### Requirement: Reply is checked against the expected reveal
The game SHALL show the AI line only when the response is HTTP 200 with `ok: true`, the
reply `line` is a string of 1–300 characters, `revealed_fact_ids` is an array of strings
with no duplicates, and it equals the expected reveal exactly: `[fact_id]` when the NPC holds the fact, otherwise `[]`. In every other case it
SHALL show the pre-written answer.

#### Scenario: Valid reply that reveals the held fact
- **WHEN** Linh holds the question's fact and the reply tags exactly that fact
- **THEN** the AI line is shown and the fact is revealed

#### Scenario: Reply tags an extra fact
- **WHEN** Linh does not hold the question's fact and the reply tags `fact_coc_no_ticket`
- **THEN** the pre-written "does not hold" answer is shown and nothing is revealed

#### Scenario: Reply misses the held fact
- **WHEN** Linh holds the question's fact but the reply tags no fact
- **THEN** the pre-written "holds" answer is shown and the fact is revealed

#### Scenario: Wrong types
- **WHEN** the reply's `line` is a number, or `revealed_fact_ids` holds a non-string or a
  duplicate id
- **THEN** the pre-written answer is shown

#### Scenario: Empty line
- **WHEN** the reply's `line` is empty
- **THEN** the pre-written answer is shown

### Requirement: Reveal and time cost do not depend on the AI
Which fact a question reveals and how many in-game minutes it costs SHALL be the same
whether the AI line or the pre-written answer is shown. Both SHALL be applied once, after
the answer is shown.

#### Scenario: Same outcome on fallback
- **WHEN** the same question is asked in two runs with the same seed, once with a valid AI
  reply and once with the backend down
- **THEN** both runs reveal the same facts and reach the same office time for that ask

### Requirement: Clock pauses while waiting
While an NPC reply request is pending, the run clock SHALL be paused with reason
`ai_wait`. The pause SHALL be released when the ask finishes for any reason: reply, error,
timeout or panel closed.

#### Scenario: Slow reply
- **WHEN** the office time is 10:00 and the backend takes 5 real seconds to answer a new
  question to an in-room NPC
- **THEN** the office time stays 10:00 while waiting and is 10:15 right after the answer
  is shown

#### Scenario: Pause released on error
- **WHEN** a request fails with a network error
- **THEN** the clock is no longer paused by `ai_wait`

### Requirement: Waiting state in the panel
While a reply is pending, the panel SHALL show a waiting indicator in the answer area, and
pressing a question SHALL NOT start another ask.

#### Scenario: Waiting indicator
- **WHEN** a request is pending
- **THEN** the answer area shows the waiting indicator and pressing any question button
  sends no request and changes nothing

### Requirement: Closing while waiting
When the player presses Esc or Close while a reply is pending, the panel SHALL close and
the ask SHALL finish with the pre-written answer, with its reveal and time cost. A reply
that arrives later SHALL be ignored.

#### Scenario: Close while waiting
- **WHEN** the player presses Esc while a request is pending
- **THEN** the panel closes, the question counts as asked with its reveal and time cost,
  the clock is not paused by `ai_wait`, and a reply that arrives later changes nothing

### Requirement: Pending ask ends with the run
When the run is reset or left while a reply is pending, the pending ask SHALL be dropped:
nothing is revealed, no time is charged, the question is not marked asked, and the clock
is not paused by `ai_wait`. A reply that arrives later SHALL change nothing.

#### Scenario: New run while waiting
- **WHEN** a reply is pending and the run is reset
- **THEN** the new run has no revealed facts and no asked questions from that ask, its
  clock is not paused by `ai_wait`, and a reply that arrives later changes nothing

### Requirement: Request timeout
The game SHALL give up on a request after the timeout in the AI data file (default 8 real
seconds) and show the pre-written answer.

#### Scenario: Backend never answers
- **WHEN** the backend does not answer within the timeout
- **THEN** the pre-written answer is shown and the clock is no longer paused by `ai_wait`

### Requirement: Per-run call budget
Each run SHALL allow the number of requests set in the AI data file (default 40). Every
sent request SHALL count, whatever its result. When the budget is used up, the game SHALL
show the pre-written answer with no request. A new run SHALL start with the full budget.

#### Scenario: Budget used up
- **WHEN** the budget is 2, two requests were already sent this run, and the player asks a
  new question
- **THEN** no request is sent and the pre-written answer is shown at once

#### Scenario: New run
- **WHEN** a run used its whole budget and the player starts a new run
- **THEN** the next new question sends a request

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

### Requirement: Re-ask shows the first shown line
The line shown the first time a question is asked in a run, AI or pre-written, SHALL be
stored for the run and shown again when the question is asked again.

#### Scenario: AI line repeated
- **WHEN** a question was answered with an AI line and the player asks it again
- **THEN** the same AI line is shown, with no request and no time cost

### Requirement: Shipped backend address
The shipped AI data file SHALL set `backend_url` to
`https://offshore-crisis-backend.vercel.app/npc-reply`, so a released web build asks the
production backend for NPC replies. Automated tests SHALL NOT send requests to this
address.

#### Scenario: Shipped NPC reply address
- **WHEN** the shipped AI data file is loaded
- **THEN** `backend_url` uses `https://`, has the host `offshore-crisis-backend.vercel.app`
  and the path `/npc-reply`

#### Scenario: Tests stay offline
- **WHEN** the GUT suite runs and a test asks an NPC a new question without setting its own
  AI config
- **THEN** no request is sent and the pre-written answer is shown
