# Design

## Context

See `proposal.md` for motivation. `game/dialogue/dialogue_offline.json` holds pre-written `holds` and `not_held` lines for every NPC and attitude, and `prompts/npc-reply/v1/system.md` instructs the AI rephraser to keep any source pointer from the base line without inventing new ones. Therefore, enforcing the rule on the base `not_held` lines in `dialogue_offline.json` and documenting it in `npc-dialogue` covers both offline and AI-assisted replies.

## Goals / Non-Goals

**Goals:**
- Record the honest `not_held` source-pointing rule in `npc-dialogue` with `When ... then ...` acceptance criteria.
- Add a deterministic GUT content test in `game/tests/unit/test_dialogue_content.gd` that maps source keywords (`ticket`, `git log`, `chat`/`chats`, `spec`, `meeting notes`/`notes`, and NPC names/roles like `client`/`Tanaka`) to holder IDs and flags `honest` `not_held` answers that name a source when the fact's other holders are not exclusively that source.

**Non-Goals:**
- Restricting `defensive`, `protective`, `nervous`, or `indirect` attitudes (those attitudes may deflect or be vague by design).
- Changing the AI prompt files unless a base line change requires updating prompt test fixtures.

## Decisions

1. **Source keyword mapping in `test_dialogue_content.gd`**
   - Map each holder prefix/id to its recognizable surface terms in `dialogue_offline.json`:
     - `artifact:ticket` → `ticket`
     - `artifact:git_log` → `git log`
     - `artifact:chat_log` → `chat log`, `chats`, `chat`
     - `artifact:spec_doc` → `spec`
     - `artifact:meeting_notes` → `meeting notes`, `notes`
     - `npc:tanaka` → `tanaka`, `client`
     - `npc:linh`, `npc:minh`, `npc:trang`, `npc:hana` → their names
   - For each question with a non-empty `fact` and an `honest` `not_held` line:
     - Compute `other_holders`: all holders of `fact` in `wrong_delivery.json` except `npc:<this_npc>`.
     - Find all sources named in the `honest` `not_held` line.
     - If any named source is not in `other_holders`, OR if `named_sources.size() == 1` and `other_holders.size() > 1`, fail the test!
   - *Alternative considered*: Disallowing all source mentions in `honest` `not_held` answers. Rejected because pointing to `artifact:ticket` when `artifact:ticket` is the *only* other holder is helpful and always accurate.

## Risks / Trade-offs

- [Keyword matching false positives] → Keep the keyword list focused on clear source references (`ticket`, `git log`, `chat log`, `chats`, `spec`, `meeting notes`, `notes`, NPC names, `client`) and verify against all current `dialogue_offline.json` lines during implementation.
