# Spec Delta

## MODIFIED Requirements

### Requirement: Facts and holders
Every fact (chain fact or red herring) SHALL have an id unique within the template, a
one-line text, and one or more possible holders. A holder SHALL be either an NPC
(`npc:<id>`, one of the template's NPCs) or an artifact (`artifact:<type>`, where type is
one of `ticket`, `git_log`, `chat_log`, `spec_doc`, `meeting_notes`). A fact MAY also
define optional per-artifact phrasing mapping one or more of its allowed artifact types
to a non-empty one-line text used when that fact appears in that artifact type.

#### Scenario: Holder ids use the interaction format
- **WHEN** a fact's holders are read
- **THEN** each holder looks like `npc:hana` or `artifact:chat_log`

#### Scenario: Optional per-artifact phrasing is loaded
- **WHEN** a fact defines per-artifact phrasing for `git_log` alongside its shared `text`
- **THEN** loading succeeds and preserves both the shared `text` and the `git_log` phrasing

#### Scenario: Missing per-artifact phrasing is valid
- **WHEN** a fact omits per-artifact phrasing
- **THEN** loading succeeds and the fact uses only its shared `text`

### Requirement: Invalid template is refused
Loading a template SHALL fail when it is not valid: a required field is missing, a fact id
is repeated, a chain has fewer than 2 or more than 4 facts, a holder or attitude is not
allowed, the red herring pool is empty, a fact's per-artifact phrasing is not a map of
allowed artifact types (held by that fact) to non-empty strings, or blame data breaks a
rule in "Blame data per root cause", "Every NPC is classified in every variant" or "Red
herrings name who they would wrongly accuse". On failure no template SHALL be returned
and the error SHALL name the file and the problem.

#### Scenario: Missing field
- **WHEN** a template without a `variants` field is loaded
- **THEN** loading fails with an error that names the file and `variants`, and no Truth
  Sheet can be generated from it

#### Scenario: Unknown holder
- **WHEN** a fact lists the holder `npc:nobody`
- **THEN** loading fails with an error that names the fact id and `npc:nobody`

#### Scenario: Variant that can never be solved
- **WHEN** a variant's chain facts can only be held by artifacts, or can only be held by
  one and the same holder
- **THEN** loading fails with an error that names the variant id

#### Scenario: Duplicate fact id
- **WHEN** two facts in a template share the same id
- **THEN** loading fails with an error that names the repeated id

#### Scenario: Variant without blame data
- **WHEN** a variant has no `blame` object, or its `not_to_blame` or `responsible` list is
  empty
- **THEN** loading fails with an error that names the variant id

#### Scenario: Unknown NPC in blame data
- **WHEN** a variant's `not_to_blame` lists `nobody`
- **THEN** loading fails with an error that names the variant id and `nobody`

#### Scenario: NPC left out of the blame lists
- **WHEN** a variant does not list `linh` in any of its three blame lists
- **THEN** loading fails with an error that names the variant id and `linh`

#### Scenario: NPC in two blame lists
- **WHEN** a variant lists `minh` in both `not_to_blame` and `may_blame`
- **THEN** loading fails with an error that names the variant id and `minh`

#### Scenario: Unknown NPC in a red herring
- **WHEN** a red herring's `implicates` lists `nobody`
- **THEN** loading fails with an error that names the red herring id and `nobody`

#### Scenario: Implicates on a chain fact
- **WHEN** a chain fact has an `implicates` field
- **THEN** loading fails with an error that names the fact id and `implicates`

#### Scenario: Unknown artifact type in per-artifact phrasing
- **WHEN** a fact defines per-artifact phrasing for an unknown key such as `email` or an
  artifact type not in that fact's `holders`
- **THEN** loading fails with an error that names the fact id and that key

#### Scenario: Empty per-artifact phrasing
- **WHEN** a fact defines an empty or whitespace-only string in its per-artifact phrasing
- **THEN** loading fails with an error that names the fact id and that artifact type
