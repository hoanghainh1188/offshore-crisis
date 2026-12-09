# Spec Delta

## MODIFIED Requirements

### Requirement: Documents are built from the Truth Sheet
A document SHALL show every fact (chain fact or red herring) whose holder in the run's
Truth Sheet is that artifact type, using that fact's phrasing for that artifact type when
defined and falling back to its shared `text` otherwise, mixed with filler lines for that
type taken from a data file. A document SHALL NOT show facts held by anyone else. The
same Truth Sheet SHALL always produce the same document text. Fact discovery, the clue
board, and the reveal logic SHALL continue to identify facts by their fact id so the same
fact still counts once wherever it is found.

#### Scenario: Fact held by the chat log
- **WHEN** the run's Truth Sheet gives a fact the holder `artifact:chat_log` and the player
  opens Chat log
- **THEN** the document contains that fact's `chat_log` phrasing if defined, or its shared
  `text` otherwise

#### Scenario: Fact with per-artifact phrasing falls back for other artifacts
- **WHEN** a fact defines phrasing only for `git_log` and the Truth Sheet gives it the
  holder `artifact:ticket`
- **THEN** opening Ticket shows the fact's shared `text`

#### Scenario: Fact id stays unchanged across phrasings
- **WHEN** a document displays a fact using its per-artifact phrasing and the player opens
  that document
- **THEN** the revealed fact id and clue board entry use the same fact id as when the fact
  is found from another holder

#### Scenario: Fact held elsewhere
- **WHEN** a fact's holder is `npc:linh` or `artifact:ticket` and the player opens Chat log
- **THEN** the Chat log document does not contain that fact's text

#### Scenario: Artifact with no facts this run
- **WHEN** no fact in the Truth Sheet is held by `artifact:meeting_notes` and the player
  opens Meeting notes
- **THEN** the document shows only filler lines and reveals nothing

#### Scenario: Same case, same text
- **WHEN** the same document is opened twice in one run
- **THEN** both times it shows the same lines in the same order

### Requirement: Git log reads as a commit history
The Git log document SHALL show filler lines written as commits (short hash, date, author,
message) for the fictional project, and SHALL show every fact held by `artifact:git_log`
this run, following the same Truth Sheet rules as the other documents. Any shipped fact
whose `holders` include `artifact:git_log` and whose shared `text` does not read as a
commit entry SHALL provide `git_log` phrasing formatted as a commit line (with no ticket
ID when the fact is about a missing ticket).

#### Scenario: Fact held by the git log
- **WHEN** the run's Truth Sheet gives `rh_timezone_config` the holder `artifact:git_log`
  and the player opens Git log
- **THEN** the document contains that fact's text and at least one commit filler line

#### Scenario: Git log holds nothing
- **WHEN** no fact in the Truth Sheet is held by `artifact:git_log` and the player opens
  Git log
- **THEN** the document shows only commit filler lines and reveals nothing

#### Scenario: Missing-ticket fact in Git log
- **WHEN** `fact_coc_no_ticket` is held by `artifact:git_log` and the player opens Git log
- **THEN** the Git log shows a commit line without a ticket ID rather than the shared prose
  conclusion, and still reveals `fact_coc_no_ticket`
