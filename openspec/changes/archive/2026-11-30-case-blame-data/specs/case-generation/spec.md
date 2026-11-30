## ADDED Requirements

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

## MODIFIED Requirements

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

### Requirement: Invalid template is refused
Loading a template SHALL fail when it is not valid: a required field is missing, a fact id
is repeated, a chain has fewer than 2 or more than 4 facts, a holder or attitude is not
allowed, the red herring pool is empty, or blame data breaks a rule in "Blame data per root
cause", "Every NPC is classified in every variant" or "Red herrings name who they would
wrongly accuse". On failure no template SHALL be returned and the error SHALL name the file
and the problem.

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
