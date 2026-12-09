# Proposal

## Why

When an honest NPC does not hold a fact, pointing the player to a single source (such as the chat log) when another possible holder (such as Tanaka-san) actually holds the fact in that run misleads the player and wastes in-game time (PR #23 review, issue #25). Recording this rule in the `npc-dialogue` spec and enforcing it with a content test ensures both offline dialogue and AI-rephrased NPC replies follow it.

## What Changes

- Add a requirement to `npc-dialogue` stating that an `honest` NPC's `not_held` answer MAY point to a specific source only if every other possible holder of that fact in the case template is that source (when multiple other holders exist, it MUST NOT point to a single source unless it covers all of them or stays non-committal).
- Add a GUT content test in `game/tests/unit/test_dialogue_content.gd` that walks every question's fact holders in `wrong_delivery.json` and flags any `honest` `not_held` answer that names a source when the fact has other possible holders besides that source.
- Fix any `honest` `not_held` line in `game/dialogue/dialogue_offline.json` (and sync `backend/data/game/dialogue/dialogue_offline.json`) if the new test flags any violation.

## Capabilities

### New Capabilities

<!-- None -->

### Modified Capabilities

- `npc-dialogue`: Require `honest` `not_held` answers to point to a specific source only when every other possible holder of that fact in the case template is that source.

## Impact

- `openspec/specs/npc-dialogue/spec.md` (via delta spec)
- `game/tests/unit/test_dialogue_content.gd`
- `game/dialogue/dialogue_offline.json` and `backend/data/game/dialogue/dialogue_offline.json` (only if any line violates the rule)
