## MODIFIED Requirements

### Requirement: Screen after the report choice
After the report choice, the game SHALL show the meeting screen with `17:00`. After a
submitted report, the screen SHALL first show "Tanaka-san is reading your report…" until
the run's grade is stored, then "You handed in your report." After no report, it SHALL
show "You went into the meeting with no report." at once. The clock SHALL NOT run on this
screen. For now this screen SHALL be a placeholder with no other interaction and SHALL NOT
show scores or feedback.

#### Scenario: After submitting a report
- **WHEN** the player submits a report and the grade is stored
- **THEN** the meeting screen shows `17:00` and "You handed in your report."

#### Scenario: While the report is graded
- **WHEN** the player submits a report and the grade request is still pending
- **THEN** the meeting screen shows `17:00` and "Tanaka-san is reading your report…", and
  the clock has not moved

#### Scenario: After submitting nothing
- **WHEN** the player confirms Submit nothing
- **THEN** the meeting screen shows `17:00` and "You went into the meeting with no report."
  with no waiting line
