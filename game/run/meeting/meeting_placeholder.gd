class_name MeetingPlaceholder
extends Control
## Meeting at 17:00 after the report choice (specs/incident-report "Screen after the report
## choice"). Only says which choice was made; grading and the ending come in later changes.

const SUBMITTED_TEXT: String = "You handed in your report."
const NO_REPORT_TEXT: String = "You went into the meeting with no report."

@onready var _message_label: Label = %MessageLabel


func show_choice(report: IncidentReport) -> void:
	_message_label.text = SUBMITTED_TEXT if report.submitted else NO_REPORT_TEXT
