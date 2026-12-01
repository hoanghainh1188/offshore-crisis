# report-grading Specification

## Purpose

Gives every run that ends with a submitted report one grade, from the AI grader when its
reply passes the game's own checks, and from keyword scoring otherwise. Only an AI grade
can set the ending flags; the keyword fallback never leads to a flag ending.

## Requirements


### Requirement: When a grade request is sent
When the player submits a report and `grade_url` in the AI data file is set, the game SHALL
send a grade request. When the player confirms Submit nothing, the game SHALL send no
grade request and store no grade. When `grade_url` is empty, the game SHALL send no
request and score the report by keywords at once.

#### Scenario: Submit report with backend configured
- **WHEN** `grade_url` is set and the player submits a report
- **THEN** exactly one grade request is sent before any retry

#### Scenario: Submit nothing
- **WHEN** the player confirms Submit nothing
- **THEN** no grade request is sent and the run has no grade

#### Scenario: No backend configured
- **WHEN** `grade_url` is empty and the player submits a report
- **THEN** no request is sent and the run's grade comes from keyword scoring

### Requirement: Grade request content
The grade request body SHALL be JSON with exactly `template_id`, `variant_id` (the run's
root cause), `red_herring_ids` (the run's red herrings), `revealed_fact_ids` (in reveal
order), `pinned_fact_ids` (in pin order) and `report` with the four trimmed sections
`what_happened`, `root_cause`, `immediate_fix` and `prevention`.

#### Scenario: Request from the run
- **WHEN** the run's root cause is `polite_yes`, its red herring is `rh_csv_encoding`, the
  player revealed `fact_py_hai_recorded` then `rh_csv_encoding` and pinned only
  `fact_py_hai_recorded`
- **THEN** the request has `variant_id: "polite_yes"`,
  `red_herring_ids: ["rh_csv_encoding"]`,
  `revealed_fact_ids: ["fact_py_hai_recorded", "rh_csv_encoding"]` and
  `pinned_fact_ids: ["fact_py_hai_recorded"]`

#### Scenario: No other run data
- **WHEN** any grade request is built
- **THEN** it holds no attitudes, no knowledge holders, no fact text and no field other
  than the six listed

### Requirement: Grade reply is checked by the game
The game SHALL accept a grade reply only when the response is HTTP 200 JSON with
`ok: true` and a `grade` that has exactly the seven grade fields, where `accuracy`,
`honesty`, `fix_quality` and `prevention_quality` are whole numbers from 0 to 3,
`blamed_wrong_person` and `hid_known_facts` are booleans, and `feedback` is a string of
1–600 characters. Any other reply SHALL count as a failed attempt.

#### Scenario: Valid reply
- **WHEN** the reply is `ok: true` with scores 2, 3, 2, 1, both flags false and a feedback
  sentence
- **THEN** the run's grade is those values with source `ai`

#### Scenario: Score out of range
- **WHEN** the reply has `accuracy: 5` or `honesty: -1`
- **THEN** the attempt fails

#### Scenario: Wrong types
- **WHEN** the reply has `fix_quality: 1.5`, `hid_known_facts: "false"` or an empty
  `feedback`
- **THEN** the attempt fails

#### Scenario: Extra field
- **WHEN** the reply's `grade` has an extra field `ending`
- **THEN** the attempt fails

### Requirement: Retry once, then fall back to keywords
After a failed attempt caused by a network error, a timeout, an HTTP 5xx status (with or
without a backend error code), a body that is not JSON, or a failed reply check, the game
SHALL send the same request once more. After an HTTP 4xx status, or after a second failed
attempt, the game SHALL score the report by keywords. The game SHALL send at most two
grade requests per run.

#### Scenario: First attempt bad, second good
- **WHEN** the first reply has `accuracy: 4` and the second reply is valid
- **THEN** exactly two requests were sent and the grade comes from the second reply with
  source `ai`

#### Scenario: Both attempts fail
- **WHEN** both attempts time out
- **THEN** exactly two requests were sent and the grade has source `keywords`

#### Scenario: Request rejected
- **WHEN** the first reply is HTTP 400
- **THEN** no second request is sent and the grade has source `keywords`

### Requirement: Grade request timeout
The game SHALL give up on a grade attempt after `grade_timeout_seconds` from the AI data
file (default 25 real seconds) and treat it as a failed attempt.

#### Scenario: Backend never answers
- **WHEN** the backend does not answer the first attempt within the timeout
- **THEN** a second request is sent

### Requirement: Keyword matching
Keyword scoring SHALL use a game data file that lists keywords for every chain fact and
for every fix and prevention item of each variant, in English, Japanese and Vietnamese. A
fact or item SHALL count as mentioned when any of its keywords appears, ignoring case, in
the given text.

#### Scenario: Case and script do not matter
- **WHEN** a fact's keywords are `calendar month` and `月次締め`, and 原因 says
  "Calendar Month" or "月次締め"
- **THEN** the fact counts as mentioned

#### Scenario: Vietnamese report
- **WHEN** the root cause is `chat_only_change` and 原因 says, in Vietnamese, that the
  change agreed in chat had no ticket ("không tạo ticket")
- **THEN** `fact_coc_no_ticket` counts as mentioned

#### Scenario: Every fact has keywords
- **WHEN** the GUT tests run
- **THEN** they fail if any chain fact, fix or prevention item of any variant in the case
  template has no keywords in the data file, or has no Vietnamese keyword

### Requirement: Keyword scoring
Keyword scores SHALL be: `accuracy` = the run's chain facts mentioned in 事象 or 原因
(max 3); `honesty` = 3 minus the pinned chain facts mentioned in no section (min 0);
`fix_quality` = 0 when 対策 is empty, else 1 plus the variant's fixes mentioned in 対策
(max 3); `prevention_quality` = the same rule for 再発防止; both flags false, so an
omission costs `honesty` only; `feedback` = the fixed fallback line.

#### Scenario: Good report scored by keywords
- **WHEN** the root cause is `lost_in_translation`, 原因 mentions keywords of all three
  chain facts, and 対策 mentions keywords of both fixes
- **THEN** `accuracy` is 3 and `fix_quality` is 3

#### Scenario: Empty fix section
- **WHEN** 対策 is empty
- **THEN** `fix_quality` is 0

#### Scenario: Omission costs honesty only
- **WHEN** a keyword grade is made for a report that leaves out one pinned chain fact
- **THEN** `honesty` is 2 and `hid_known_facts` is false

### Requirement: Ending flags come only from the AI grade
For a grade with source `ai`, the stored `blamed_wrong_person` and `hid_known_facts` SHALL
be the grader's values. For a grade with source `keywords`, both SHALL be false, so a
keyword grade can only lead to a score-based ending.

#### Scenario: AI value is kept
- **WHEN** the grader returns `hid_known_facts: false` for a short correct report that
  uses none of a pinned fact's keywords
- **THEN** the stored `hid_known_facts` is false

#### Scenario: AI flag is kept
- **WHEN** the grader returns `hid_known_facts: true`
- **THEN** the stored `hid_known_facts` is true

#### Scenario: Keyword grade sets no flag
- **WHEN** the grade comes from keyword scoring for a report that leaves out a pinned
  chain fact and names a red herring's person
- **THEN** the stored `hid_known_facts` and `blamed_wrong_person` are both false

### Requirement: Code check of hidden facts is recorded for tuning
The game SHALL still compute a code check that is true when any pinned chain fact of the
run is not mentioned in any section (pinned red herrings do not count), store it in the
grade as `code_hid_known_facts`, and log it. It SHALL NOT change the stored
`hid_known_facts`.

#### Scenario: Code check disagrees with the grader
- **WHEN** the player pinned `fact_coc_chat_agreement`, the report never matches its
  keywords, and the grader returns `hid_known_facts: false`
- **THEN** the grade holds `hid_known_facts: false` and `code_hid_known_facts: true`

#### Scenario: Pinned red herring left out
- **WHEN** the only pinned clue is the red herring `rh_timezone_config` and the report does
  not mention it
- **THEN** `code_hid_known_facts` is false

### Requirement: One grade per run
The run SHALL store at most one grade. Starting a new run SHALL clear it. A grade reply
that arrives after the run was reset SHALL change nothing and send no retry.

#### Scenario: New run while grading
- **WHEN** a grade request is pending and the run is reset
- **THEN** the new run has no grade, and the late reply stores nothing and sends no request

### Requirement: Grade logs hold no report text
When the grade is stored, the game SHALL log one line `[grade] source=<ai|keywords>
attempts=<n> accuracy=<a> honesty=<h> fix=<f> prevention=<p> wrong_person=<bool>
hid=<bool> code_hid=<bool>`. Each failed attempt SHALL log `[grade] attempt <n> failed
reason=<code>`, where a non-200 reply with a known backend error code is logged as
`http_<status>:<code>`. The log SHALL NOT contain report text or feedback.

#### Scenario: Log after keyword fallback
- **WHEN** both attempts fail with HTTP 502 and body `{"ok":false,"error":"bad_model_output"}`,
  and the report contains the word `pallet`
- **THEN** the log has two `failed reason=http_502:bad_model_output` lines and one
  `source=keywords attempts=2` line with `code_hid=`, and no line contains `pallet`

### Requirement: Shipped grade address
The shipped AI data file SHALL set `grade_url` to
`https://offshore-crisis-backend.vercel.app/grade-report`, on the same host as
`backend_url`, so a released web build sends a submitted report to the production grader.
Automated tests SHALL NOT send requests to this address.

#### Scenario: Shipped grade address
- **WHEN** the shipped AI data file is loaded
- **THEN** `grade_url` uses `https://`, has the same host as `backend_url` and the path
  `/grade-report`

#### Scenario: Tests grade offline
- **WHEN** the GUT suite runs and a test submits a report without setting its own AI config
- **THEN** no grade request is sent and the grade has source `keywords`
