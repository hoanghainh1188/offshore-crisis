# Spec Delta

## ADDED Requirements

### Requirement: Honest non-held answers only point to a guaranteed source
When an NPC with attitude `honest` does not hold a question's fact, the `not_held` answer
MAY point the player to a specific source (an artifact or another NPC) only if every
possible holder of that fact in the case template other than this NPC is that source. When
a fact has multiple other possible holders, the `honest` `not_held` answer SHALL NOT
direct the player to only one of them.

#### Scenario: Only one other holder exists
- **WHEN** an `honest` NPC does not hold a fact whose only other possible holder in the
  case template is `artifact:ticket`
- **THEN** the `not_held` answer may point the player to the ticket

#### Scenario: Multiple other holders exist
- **WHEN** an `honest` NPC does not hold a fact whose other possible holders in the case
  template include both `artifact:chat_log` and `npc:tanaka`
- **THEN** the `not_held` answer does not point the player solely to the chat log or
  solely to Tanaka-san

#### Scenario: Content test catches misleading source pointer
- **WHEN** the dialogue content test checks every `honest` `not_held` answer against the
  fact's possible holders in the case template
- **THEN** any `honest` `not_held` answer that names a source when another possible holder
  could hold the fact fails the test
