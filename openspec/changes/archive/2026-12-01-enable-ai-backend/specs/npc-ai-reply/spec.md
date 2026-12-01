## ADDED Requirements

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
