class_name MeetingPlaceholder
extends Control
## Meeting at 17:00 after the report choice (specs/incident-report "Screen after the report
## choice"). Says which choice was made and waits for the grade; the ending comes later.

const SUBMITTED_TEXT: String = "You handed in your report."
const NO_REPORT_TEXT: String = "You went into the meeting with no report."
const GRADING_TEXT: String = "Tanaka-san is reading your report…"

@onready var _message_label: Label = %MessageLabel


## `grade_pending` is true while a submitted report is still being graded.
func show_choice(report: IncidentReport, grade_pending: bool = false) -> void:
	if not report.submitted:
		_message_label.text = NO_REPORT_TEXT
	else:
		_message_label.text = GRADING_TEXT if grade_pending else SUBMITTED_TEXT


func show_graded() -> void:
	_message_label.text = SUBMITTED_TEXT
