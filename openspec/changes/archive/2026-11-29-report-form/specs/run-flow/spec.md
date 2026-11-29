# Spec Delta

## MODIFIED Requirements

### Requirement: Time up moves the player to the meeting
When the investigation clock reports "time up", the game SHALL leave the office room and
show the report form (specs/incident-report), whatever the player was doing. The report
form SHALL show `17:00` and a line saying the meeting with the client is starting and the
report is due. The meeting screen SHALL be shown only after the player's report choice.

#### Scenario: Countdown reaches zero
- **WHEN** the office clock reaches 17:00
- **THEN** the office room is no longer shown and the report form is shown with `17:00`

#### Scenario: Interrupted mid-walk
- **WHEN** the clock runs out while the player is holding a movement key
- **THEN** the report form is shown, nothing moves on it, and the held key types nothing
  into the sections

#### Scenario: Clock is stopped on the meeting screen
- **WHEN** the report form or the meeting screen is shown
- **THEN** the investigation clock no longer runs and "time up" is not reported again

#### Scenario: Interrupted with a panel open
- **WHEN** the clock runs out while a dialogue panel, an artifact or the clue board is open
- **THEN** the report form is shown and none of those panels is shown over it
