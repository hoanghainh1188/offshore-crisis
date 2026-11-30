# Design

## Context

- `game/case/templates/wrong_delivery.json` is validated by `CaseTemplateLoader` and built
  into a typed `CaseTemplate`. Each variant has `chain` and `fix_space`; red herrings are
  plain facts.
- `backend/data/game/case/templates/wrong_delivery.json` is a byte-for-byte copy made by
  `npm run sync-data`; `npm test` fails when the copy is stale. The backend zod schema
  strips unknown keys, so new fields do not break `/npc-reply`.
- PR #37 (`backend-grade-report`) will read the new fields to decide
  `blamed_wrong_person`. This change only defines and validates the data.

## Goals / Non-Goals

**Goals:**
- One place (case data) answers "is blaming this person wrong for this root cause?".
- The loader refuses broken blame data with an error that names the variant or red herring.

**Non-Goals:**
- Deciding `blamed_wrong_person` in code; that stays in the grader (PR #37) and the
  game-side fallback (PR #38).
- Adding blame data to the Truth Sheet or the ending screen.

## Decisions

### 1. Group the fields under a `blame` object per variant
`{"blame": {"not_to_blame": [...], "not_sole_blame": [...], "responsible": [...]}}`.
Keeps the variant readable and gives the grader one object to copy into its prompt.
*Alternative:* flat fields on the variant, as the issue sketched. Rejected only for
grouping; the names are the issue's.

### 2. Ids are plain NPC ids (`"minh"`), not `npc:minh` and not role names
Blame is always about a person in this template, and every role maps to exactly one NPC.
Plain ids match `npcs[].id`, which the report and grader already use. *Alternative:* the
`npc:<id>` holder form; rejected because artifacts can never be blamed, so the prefix only
adds noise.

### 3. Add `not_sole_blame` next to `not_to_blame`
The issue's Hana case is not "never blame Hana" (her unconfirmed note is part of the cause)
but "do not put it all on her". A single list cannot say that. NPCs in neither list are
judged by the grader against `responsible`.

### 4. `responsible` is text, not ids
The real owner in all three variants is a process gap (no glossary, chat change not written
down, はい not confirmed). Text the grader can compare with the report's 原因 section fits
that better than ids. Required and non-empty so the rubric always has a target.

### 5. Red herring people: written in data as `implicates`, not derived
Deriving "every holder of a red herring is not to blame" is wrong: `linh` holds
`rh_timezone_config` but fairly shares the cause in `chat_only_change`. So the data says
which people a red herring would wrongly accuse; the grader treats blaming them *for that
red herring* as wrong. `implicates` is optional (`rh_csv_encoding` accuses nobody) and is
kept separate from a variant's `not_to_blame`.

### 6. Shipped values

| Variant | `not_to_blame` | `not_sole_blame` | `responsible` |
|---|---|---|---|
| `lost_in_translation` | minh, trang, tanaka | hana | A translation marked "to confirm" was never confirmed with the client; no glossary of the client's business terms. |
| `chat_only_change` | minh, trang, hana, tanaka | linh | A change agreed in chat was never copied into the spec or a ticket. |
| `polite_yes` | minh, trang, tanaka | hana, linh | An indirect はい was recorded as approval without a written yes/no confirmation; the client's follow-up was never answered. |

Red herrings: `rh_junior_null_fix` → minh, `rh_late_regression_run` → trang,
`rh_timezone_config` → linh, `rh_csv_encoding` → none.

Tanaka is never to blame: blaming the client for being indirect or for asking in chat is
the exact failure the game teaches against.

### 7. Validation lives in `CaseTemplateLoader` beside the other rules
New helper `_validate_blame(variant, npc_ids)` and an `implicates` check inside
`_validate_facts`, returning the same "" / problem strings. `CaseTemplate.Variant` gains
`not_to_blame: Array[StringName]`, `not_sole_blame: Array[StringName]`,
`responsible: Array[String]`; `CaseTemplate.Fact` gains `implicates: Array[StringName]`
(empty for chain facts).

## Risks / Trade-offs

- [The shipped values are a design call, not something tests can prove] → They are in the
  table above for Harry's review; changing them later is a data edit logged in
  `playtest/tuning-log.md`.
- [Backend copy goes stale] → Task to run `npm run sync-data` and `npm test` in the same
  commit.
- [Format break for other templates] → Only one template exists; future templates follow
  the spec.
