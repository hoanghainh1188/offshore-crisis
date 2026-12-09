# endings Specification

## Purpose
Decides one of the five run endings from the player's report choice and grade using
data-driven thresholds and copy, and presents the ending screen with the hidden truth,
missed facts, grader feedback, and a New case action.

## Requirements

### Requirement: Five endings decided from report and grade
The game SHALL decide one ending (`Trust Restored`, `Follow-up Required`, `Wrong Culprit`,
`Cover-up`, or `Escalation`) from the report and `GradeResult` using thresholds from a
data file, in order: (1) no report -> `Escalation`; (2) `hid_known_facts` -> `Cover-up`;
(3) `blamed_wrong_person` -> `Wrong Culprit`; (4) `accuracy <= escalation_max_accuracy`
-> `Escalation`; (5) `Trust Restored` bar met -> `Trust Restored`; (6) else
`Follow-up Required`.

#### Scenario: No report submitted leads to Escalation
- **WHEN** the player confirmed Submit nothing (`report.submitted` is false)
- **THEN** the ending is `Escalation`

#### Scenario: Hiding known facts leads to Cover-up even if wrong person is also blamed
- **WHEN** a submitted report's grade has `hid_known_facts = true` (whether
  `blamed_wrong_person` is false or true)
- **THEN** the ending is `Cover-up`

#### Scenario: Blaming the wrong person leads to Wrong Culprit
- **WHEN** a submitted report's grade has `hid_known_facts = false` and
  `blamed_wrong_person = true`
- **THEN** the ending is `Wrong Culprit`

#### Scenario: Low accuracy leads to Escalation
- **WHEN** both ending flags are false and `accuracy <= escalation_max_accuracy` (default 1)
- **THEN** the ending is `Escalation`

#### Scenario: High accuracy, honesty, and solution quality restore trust
- **WHEN** both ending flags are false, `accuracy >= trust_min_accuracy` (default 2),
  `honesty >= trust_min_honesty` (default 3), and
  `fix_quality + prevention_quality >= trust_min_solution_sum` (default 4)
- **THEN** the ending is `Trust Restored`

#### Scenario: Middle band leads to Follow-up Required
- **WHEN** both ending flags are false, `accuracy > escalation_max_accuracy`, and the
  `Trust Restored` thresholds are not met
- **THEN** the ending is `Follow-up Required`

### Requirement: Ending copy and logging
Ending titles and summaries SHALL be loaded from a game data file, with a non-empty title
and summary for every ending id. When the ending is decided, the game SHALL log one line
`[ending] id=<ending> source=<ai|keywords|none>` with no report text.

#### Scenario: Every ending id has data-driven copy
- **WHEN** the ending copy data file is loaded
- **THEN** all five ending ids have a non-empty title and summary

#### Scenario: Ending decision is logged without report text
- **WHEN** the ending is decided for a run
- **THEN** `[ending] id=<ending> source=<ai|keywords|none>` is logged and no report text
  appears in the log

### Requirement: Ending screen reveals the truth, missed facts, and feedback
The ending screen SHALL display the ending title and summary, the hidden truth (root cause,
chain facts with holders, fixes, prevention, and responsible gaps), unrevealed chain facts,
and grader feedback (plus scores when graded, and `Graded offline` for keyword grades).
When `blamed_wrong_person` is true, it SHALL note the wrong blame and list who was not to
blame from the variant's blame data.

#### Scenario: Missed chain facts are listed
- **WHEN** the run's chain has 3 facts and the player revealed 2 of them
- **THEN** the ending screen's missed section lists the 1 unrevealed chain fact and does
  not list the 2 revealed ones

#### Scenario: No missed chain facts
- **WHEN** the player revealed every fact in the run's chain
- **THEN** the ending screen states that no key facts were missed

#### Scenario: Graded report shows scores and feedback
- **WHEN** the ending screen opens after a graded report
- **THEN** it shows the four scores (`accuracy`, `honesty`, `fix_quality`,
  `prevention_quality`), the grader's `feedback` text, and `Graded offline` when
  `source == keywords`

#### Scenario: Cover-up with both flags shows wrong-blame note and not-to-blame list
- **WHEN** the ending is `Cover-up` and `blamed_wrong_person` is also true
- **THEN** the ending screen shows an extra line noting that someone was wrongly blamed
  and lists who was not to blame from the variant's blame data

#### Scenario: No report shows Escalation without scores
- **WHEN** the ending screen opens after Submit nothing
- **THEN** it shows `Escalation`, a fixed no-report line instead of scores, and still
  reveals the full hidden truth and missed facts

### Requirement: New case starts a fresh run
The ending screen SHALL include a `New case` button. Pressing `New case` SHALL reset the
run state (clearing the Truth Sheet, revealed facts, asked questions, clue board, report,
and grade) and return to the briefing screen ready to start a new investigation.

#### Scenario: Pressing New case returns to briefing with clean state
- **WHEN** the player presses `New case` on the ending screen
- **THEN** the briefing screen is shown, `GameState.grade` and `GameState.report` are
  null, `GameState.revealed_fact_ids` is empty, and pressing `Start` begins a new case
