# Spec Delta

## MODIFIED Requirements

### Requirement: Screen after the report choice
After the report choice, the game SHALL show the meeting screen with `17:00`. After a
submitted report, the screen SHALL first show "Tanaka-san is reading your report…" until
the run's grade is stored, then "You handed in your report." with a `Continue` button.
After no report, it SHALL show "You went into the meeting with no report." with a
`Continue` button at once. The clock SHALL NOT run on this screen. Pressing `Continue`
SHALL open the ending screen (`endings`).

#### Scenario: After submitting a report
- **WHEN** the player submits a report and the grade is stored
- **THEN** the meeting screen shows `17:00`, "You handed in your report.", and an enabled
  `Continue` button

#### Scenario: While the report is graded
- **WHEN** the player submits a report and the grade request is still pending
- **THEN** the meeting screen shows `17:00` and "Tanaka-san is reading your report…", the
  `Continue` button is not usable yet, and the clock has not moved

#### Scenario: After submitting nothing
- **WHEN** the player confirms Submit nothing
- **THEN** the meeting screen shows `17:00`, "You went into the meeting with no report.",
  and an enabled `Continue` button with no waiting line

#### Scenario: Continue opens the ending screen
- **WHEN** the player presses `Continue` on the meeting screen
- **THEN** the ending screen is shown
