# incident-report Specification

## Purpose

Defines the 5 PM report form: the four free-text sections the player fills in after the
investigation, the limits on them, and how the player submits a report or no report.

## Requirements

### Requirement: Report form has four sections
The report form SHALL show four free-text sections in this order, each labelled with its
Japanese term and its English meaning: 事象 What happened, 原因 Root cause, 対策 Immediate
fix, 再発防止 Prevention. The section labels SHALL be read from a game data file. The form
SHALL ask for the report in English. All four sections SHALL start empty.

#### Scenario: Form opens
- **WHEN** the report form is shown
- **THEN** it shows four empty sections labelled 事象 What happened, 原因 Root cause,
  対策 Immediate fix and 再発防止 Prevention, in that order, and a line asking for the
  report in English

#### Scenario: Section labels render on web
- **WHEN** the report form is shown in the web build
- **THEN** every Japanese character in the section labels is drawn, with no empty boxes

#### Scenario: Edit a label in data
- **WHEN** the label of a section is changed in the data file and the form is opened
- **THEN** the form shows the new label

#### Scenario: First section has focus
- **WHEN** the report form opens
- **THEN** the 事象 section has keyboard focus, so the player can type without the mouse

### Requirement: Report form lists the revealed clues
Beside the sections, the report form SHALL list every fact revealed this run, each with
the same text and source label as its clue card. Pinned clues SHALL come first in pin
order and be marked "Pinned"; the other revealed clues SHALL follow in reveal order.
Unrevealed facts SHALL NOT be listed. The list SHALL be read-only.

#### Scenario: Revealed clues are listed
- **WHEN** the run revealed three facts and the report form opens
- **THEN** the list shows those three facts, each with its clue-card text and source label,
  and no other fact

#### Scenario: Pinned clues come first
- **WHEN** the run revealed facts A, B and C in that order, and only C was pinned
- **THEN** the list shows C marked "Pinned" first, then A and B in that order, unmarked

#### Scenario: No clues revealed
- **WHEN** the run revealed no facts and the report form opens
- **THEN** the list shows the line "You found no clues today." and no clue entries

#### Scenario: List is not editable
- **WHEN** the player clicks, drags or types on a clue in the list
- **THEN** the clue's text and order do not change, nothing is pinned, unpinned or linked,
  and no clue text is copied into a section

#### Scenario: List does not take focus on open
- **WHEN** the report form opens with revealed clues
- **THEN** the 事象 section has keyboard focus, and Tab from 再発防止 goes to Submit report
  without stopping on the list

#### Scenario: Long list fits the screen
- **WHEN** every fact of the case template is revealed and the screen is 640×360
- **THEN** the list scrolls inside its own area, every clue can be scrolled into view, and
  the four sections and both buttons stay fully on screen

### Requirement: Sections accept multi-line free text
Each section SHALL accept typed and pasted text, including line breaks. The Tab key SHALL
move focus to the next control instead of inserting a tab character.

#### Scenario: Type a multi-line answer
- **WHEN** the player types two lines separated by Enter into the 原因 section
- **THEN** the section keeps both lines

#### Scenario: Tab moves to the next section
- **WHEN** the 事象 section has focus and the player presses Tab
- **THEN** the 原因 section has focus and no tab character was added to 事象

### Requirement: Each section has a character limit
Each section SHALL hold at most the per-section limit read from the data file (default
600 characters). Each section SHALL show a live counter `<used> / <limit>`. Input or a paste
that would go over the limit SHALL be cut at the limit.

#### Scenario: Counter updates while typing
- **WHEN** the player types 12 characters into the 対策 section
- **THEN** that section's counter shows `12 / 600`

#### Scenario: Typing at the limit
- **WHEN** a section holds 600 characters and the player types one more
- **THEN** the section still holds the same 600 characters and the counter shows
  `600 / 600`

#### Scenario: Pasting past the limit
- **WHEN** the player pastes 700 characters into an empty section
- **THEN** the section holds the first 600 characters and the counter shows `600 / 600`

#### Scenario: Limit comes from data
- **WHEN** the limit in the data file is changed to 300 and the form is opened
- **THEN** every counter shows `0 / 300` and no section accepts more than 300 characters

### Requirement: Report form has no countdown
While the report form is shown, the investigation clock SHALL NOT run and the form SHALL
NOT show a running timer or end on its own. The player SHALL be able to stay on the form
for any length of time.

#### Scenario: Waiting on the form
- **WHEN** the report form has been shown for 20 real-time minutes with no input
- **THEN** the form is still shown, the sections keep their text, and the clock has not
  moved

### Requirement: Player can submit the report
The form SHALL have a Submit report button. It SHALL be disabled while every section is
empty or only whitespace, and enabled as soon as any section has other text. Pressing it
SHALL store the report for the run as four strings with leading and trailing whitespace
removed, mark the run as "report submitted", and leave the form.

#### Scenario: Submit disabled on an empty form
- **WHEN** the report form opens, or every section holds only spaces and line breaks
- **THEN** the Submit report button is disabled

#### Scenario: Submit a partial report
- **WHEN** only the 事象 section has text and the player presses Submit report
- **THEN** the run stores a submitted report whose 事象 is that text, trimmed, and whose
  other three sections are empty, and the form is no longer shown

#### Scenario: Submit a full report
- **WHEN** all four sections have text and the player presses Submit report
- **THEN** the run stores all four texts, trimmed, in their sections

### Requirement: Player can submit nothing
The form SHALL have a Submit nothing button, always enabled. Pressing it SHALL ask the
player to confirm going into the meeting with no report. Confirming SHALL mark the run as
"no report" and leave the form, whatever text the sections hold. Cancelling SHALL return
to the form with all text kept.

#### Scenario: Confirm submit nothing
- **WHEN** the player presses Submit nothing and confirms
- **THEN** the run is marked "no report", no report text is stored, and the form is no
  longer shown

#### Scenario: Cancel submit nothing
- **WHEN** the player has typed in the 原因 section, presses Submit nothing and cancels
- **THEN** the form is still shown and the 原因 section keeps its text

#### Scenario: Submit nothing with text typed
- **WHEN** all four sections have text and the player presses Submit nothing and confirms
- **THEN** the run is marked "no report" and none of the typed text is stored

### Requirement: Report choice is made once per run
The player SHALL make exactly one report choice per run. After Submit report or a
confirmed Submit nothing, the form SHALL NOT accept another choice, and the stored result
SHALL NOT change for the rest of the run. Starting a new run SHALL clear it.

#### Scenario: Double click on Submit report
- **WHEN** the player clicks Submit report twice quickly
- **THEN** the report is stored once and the following screen is shown once

#### Scenario: New run clears the report
- **WHEN** a run ends with a submitted report and a new run is started
- **THEN** the new run has no stored report and is not marked "report submitted" or
  "no report"

### Requirement: Report text stays out of the log
The game SHALL NOT write the report text to the log. On the report choice it SHALL write
exactly one line: `[report] submitted` for a submitted report or `[report] none` for no
report.

#### Scenario: Log after submitting
- **WHEN** the player submits a report containing the word `pallet`
- **THEN** the log has one line `[report] submitted` and no line contains `pallet`

#### Scenario: Log after submitting nothing
- **WHEN** the player confirms Submit nothing
- **THEN** the log has one line `[report] none`

### Requirement: Screen after the report choice
After the report choice, the game SHALL show the meeting screen with `17:00`. After a
submitted report, the screen SHALL first show "Tanaka-san is reading your report…" until
the run's grade is stored, then "You handed in your report." with a `Continue` button.
After no report, it SHALL show "You went into the meeting with no report." with a
`Continue` button at once. The clock SHALL NOT run on this screen. Pressing `Continue`
SHALL open the ending screen (`endings`).

#### Scenario: After submitting a report
- **WHEN** the player submits a report and the grade is stored
- **THEN** the meeting screen shows `17:00`, "You handed in your report.", and an enabled
  `Continue` button

#### Scenario: While the report is graded
- **WHEN** the player submits a report and the grade request is still pending
- **THEN** the meeting screen shows `17:00` and "Tanaka-san is reading your report…", the
  `Continue` button is not usable yet, and the clock has not moved

#### Scenario: After submitting nothing
- **WHEN** the player confirms Submit nothing
- **THEN** the meeting screen shows `17:00`, "You went into the meeting with no report.",
  and an enabled `Continue` button with no waiting line

#### Scenario: Continue opens the ending screen
- **WHEN** the player presses `Continue` on the meeting screen
- **THEN** the ending screen is shown
