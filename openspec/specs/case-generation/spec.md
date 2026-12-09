# case-generation Specification

## Purpose

Builds the hidden Truth Sheet for one run from a case template and a seed, so every run has
a different but solvable case that later systems (artifacts, dialogue, report, grading)
read from.

## Requirements

### Requirement: Wrong Delivery template content
The game SHALL ship a "Wrong Delivery" case template as a data file. It SHALL contain three
root cause variants with ids `lost_in_translation`, `chat_only_change` and `polite_yes`,
the five NPCs `linh`, `minh`, `trang`, `hana` and `tanaka` (each with a non-empty attitude
pool drawn from `honest`, `defensive`, `vague`, `protective`, `nervous`, `indirect`), and a
red herring pool of at least three entries. Each variant SHALL include its blame data. All
names and events SHALL be fictional.

#### Scenario: Shipped template loads
- **WHEN** the shipped "Wrong Delivery" template is loaded
- **THEN** loading succeeds and the template has the three variants, the five NPCs and at
  least three red herrings

#### Scenario: Variant shape
- **WHEN** any variant of the shipped template is inspected
- **THEN** it has a short description, a chain of 2 to 4 facts, a fix space with at least
  one immediate fix and one prevention measure, and blame data

### Requirement: Facts and holders
Every fact (chain fact or red herring) SHALL have a unique id within the template, a
one-line text, and one or more holders: `npc:<id>` (a template NPC) or `artifact:<type>`
(`ticket`, `git_log`, `chat_log`, `spec_doc`, `meeting_notes`). A fact MAY also map any
of its artifact holders to an optional non-empty one-line phrasing for that artifact.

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
Loading a template SHALL fail when invalid: a required field is missing, a fact id repeats,
a chain has <2 or >4 facts, a holder or attitude is disallowed, `red_herrings` is empty,
per-artifact phrasing maps an unheld/unknown key or empty string, or blame/implicates rules
break. On failure no template SHALL be returned and the error SHALL name the file and
problem.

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

### Requirement: Truth Sheet content
Generating a case SHALL produce a Truth Sheet with: the chosen `root_cause` (variant id and
description), the variant's `chain` of facts in template order, `knowledge` that gives each
chain fact and each chosen red herring exactly one holder taken from that fact's possible
holders, an `attitude` for every NPC taken from that NPC's attitude pool, 1 or 2 distinct
`red_herrings` from the pool, and the variant's `fix_space`.

#### Scenario: Complete Truth Sheet
- **WHEN** a case is generated from the shipped template with any seed
- **THEN** the Truth Sheet has a root cause, a chain of 2 to 4 facts, one holder for every
  chain fact and red herring, an attitude for each of the five NPCs, 1 or 2 red herrings
  and a non-empty fix space

#### Scenario: Holders come from the template
- **WHEN** a case is generated
- **THEN** every holder in `knowledge` is one of the possible holders listed for that fact

#### Scenario: Red herrings are not part of the chain
- **WHEN** a case is generated
- **THEN** no red herring id is also a chain fact id, and the red herrings are distinct

### Requirement: Case is solvable
The chain of a generated case SHALL be discoverable: at least one chain fact SHALL be held
by an NPC, and the facts SHALL NOT all be held by the same holder.

#### Scenario: Not all in one place
- **WHEN** a case is generated with any seed
- **THEN** the chain facts have at least two different holders and at least one of them is
  an NPC

### Requirement: Generation is seedable
The same template and the same seed SHALL always produce an identical Truth Sheet, on every
platform the game ships on. Different seeds SHALL be able to produce different root causes.

#### Scenario: Same seed, same case
- **WHEN** a case is generated twice from the shipped template with seed 42
- **THEN** both Truth Sheets are identical in every field

#### Scenario: All variants reachable
- **WHEN** cases are generated from the shipped template with seeds 1 to 300
- **THEN** each of the three root cause variants is chosen at least once

#### Scenario: Seed is recorded
- **WHEN** a case is generated with seed 42
- **THEN** the Truth Sheet records seed 42, so the case can be reproduced later

### Requirement: Blame data per root cause
Every variant SHALL carry blame data: `not_to_blame` (non-empty list of NPC ids wrong to
blame for this root cause), `not_sole_blame` (NPC ids that share the cause but SHALL NOT be
blamed alone), `may_blame` (NPC ids a report may fairly name as owning part of the cause)
and `responsible` (non-empty list of one-line texts naming the process gap that owns the
cause). `not_sole_blame` and `may_blame` MAY be empty.

#### Scenario: Shipped variants have blame data
- **WHEN** any variant of the shipped "Wrong Delivery" template is inspected
- **THEN** it has a non-empty `not_to_blame` list and a non-empty `responsible` list

#### Scenario: Junior who followed the spec is not to blame
- **WHEN** the `chat_only_change` variant is inspected
- **THEN** `minh` is in its `not_to_blame` list

#### Scenario: Comtor and dev lead are not the sole culprits
- **WHEN** the `lost_in_translation` variant is inspected
- **THEN** `hana` and `linh` are in its `not_sole_blame` list

### Requirement: Every NPC is classified in every variant
In every variant, each template NPC SHALL appear in exactly one of `not_to_blame`,
`not_sole_blame` and `may_blame`, and no other id SHALL appear in them. There is no default
for an unlisted NPC.

#### Scenario: Shipped variants classify all five NPCs
- **WHEN** any variant of the shipped "Wrong Delivery" template is inspected
- **THEN** each of `linh`, `minh`, `trang`, `hana` and `tanaka` is in exactly one of its
  three blame lists

### Requirement: Red herrings name who they would wrongly accuse
Every red herring MAY list `implicates`: template NPC ids that a report would wrongly blame
if it took that red herring as the cause. A red herring that accuses nobody SHALL have no
`implicates` or an empty one. Chain facts SHALL NOT have `implicates`.

#### Scenario: Red herring implicates a person
- **WHEN** the shipped red herring `rh_junior_null_fix` is inspected
- **THEN** its `implicates` list contains `minh`
