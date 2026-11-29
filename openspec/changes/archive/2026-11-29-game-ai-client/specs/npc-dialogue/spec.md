# Spec Delta

## MODIFIED Requirements

### Requirement: Answer follows the Truth Sheet and attitude
Each question SHALL be about one fact or about none. When this NPC is the fact's holder in
the run's Truth Sheet, the panel SHALL show the question's "holds" answer for the NPC's
attitude this run. Otherwise, or when the question is about no fact, it SHALL show the
"does not hold" answer for that attitude. Every question SHALL have answers for every
attitude in that NPC's attitude pool. The shown text MAY be an AI phrasing of that answer
(see `npc-ai-reply`); which answer applies and what it reveals SHALL still follow these
rules.

#### Scenario: NPC holds the fact
- **WHEN** the Truth Sheet gives `fact_lit_ticket_calendar` to `npc:linh`, Linh's attitude
  is `defensive`, and the player asks Linh the question about that fact
- **THEN** the panel shows that question's defensive "holds" answer

#### Scenario: Fact held elsewhere
- **WHEN** the Truth Sheet gives `fact_lit_ticket_calendar` to `artifact:ticket` and the
  player asks Linh the same question
- **THEN** the panel shows that question's "does not hold" answer for Linh's attitude and
  nothing is revealed

#### Scenario: Fact not in this case
- **WHEN** the run's root cause is `polite_yes` and the player asks Linh about the chat
  agreement (`fact_coc_chat_agreement`)
- **THEN** the panel shows a "does not hold" answer and nothing is revealed

#### Scenario: AI phrasing keeps the rule
- **WHEN** a backend is configured, the Truth Sheet gives `fact_lit_ticket_calendar` to
  `artifact:ticket`, and the player asks Linh the question about it
- **THEN** whichever line is shown, nothing is revealed

### Requirement: Asking costs in-game time once
Asking a question for the first time in a run SHALL advance the office time by the
question cost from a data file (default 15 in-game minutes for NPCs in the room, and a
higher remote cost — default 30 in-game minutes — for calling Tanaka-san via the Meeting
Room Screen). Opening the dialogue panel SHALL NOT cost time. Asking the same question
again SHALL show the line shown the first time, cost nothing and reveal nothing. Asked
questions SHALL be marked in the list. While the panel is open the clock SHALL keep
running in real time, except while an AI reply is pending (see `npc-ai-reply`).

#### Scenario: First ask
- **WHEN** the office time is 10:00 and the player asks an in-room NPC a new question
- **THEN** the office time is at least 10:15

#### Scenario: Remote first ask
- **WHEN** the office time is 10:00 and the player asks Tanaka-san a new question via the
  Meeting Room Screen
- **THEN** the office time is at least 10:30

#### Scenario: Ask again
- **WHEN** the player asks a question they already asked in this run
- **THEN** the office time does not jump, the answer is the same and no reveal is
  announced

#### Scenario: Remote ask again
- **WHEN** the player asks Tanaka-san a question they already asked in this run
- **THEN** the office time does not jump, the answer is the same and no reveal is
  announced

#### Scenario: Marked as asked
- **WHEN** a question has been asked
- **THEN** it is shown as asked in the list, also after closing and reopening the panel

#### Scenario: Question that ends the day
- **WHEN** the office time is 16:50 and the player asks an in-room NPC a new question
- **THEN** the run moves to the meeting screen

#### Scenario: Remote question that ends the day
- **WHEN** the office time is 16:35 and the player asks Tanaka-san a new question
- **THEN** the run moves to the meeting screen

#### Scenario: Waiting for the AI does not cost real time
- **WHEN** an AI reply takes 5 real seconds to arrive
- **THEN** the remaining countdown is the same before and after the wait, apart from the
  question cost
