# Spec Delta

## MODIFIED Requirements

### Requirement: Board key opens and closes the board anywhere in the investigation
During the investigation, the board key SHALL open the board when it is closed and close
it when it is open. This SHALL work in the office and while the artifact viewer or the
dialogue panel is open, except while an AI reply is pending in the dialogue panel (see
`npc-ai-reply`), when the key SHALL do nothing. The key SHALL do nothing on the briefing
and meeting screens.

#### Scenario: Open from the office
- **WHEN** the player is walking in the office and presses the board key
- **THEN** the board opens

#### Scenario: Toggle closed
- **WHEN** the board is open and the player presses the board key
- **THEN** the board closes

#### Scenario: Open over the viewer
- **WHEN** the artifact viewer is open and the player presses the board key
- **THEN** the board opens on top of the viewer

#### Scenario: Open over the dialogue panel
- **WHEN** the dialogue panel is open, no AI reply is pending, and the player presses the
  board key
- **THEN** the board opens on top of the dialogue panel

#### Scenario: Not while an AI reply is pending
- **WHEN** the dialogue panel is waiting for an AI reply and the player presses the board
  key
- **THEN** no board opens and the panel keeps waiting

#### Scenario: Not on the briefing screen
- **WHEN** the briefing screen is shown and the player presses the board key
- **THEN** no board opens
