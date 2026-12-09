class_name MeetingPlaceholder
extends Control
## Meeting at 17:00 after the report choice (specs/incident-report "Screen after the report
## choice"). Waits for the grade when a report was submitted, then lets the player continue
## to the ending screen.

signal continue_pressed

const SUBMITTED_TEXT: String = "You handed in your report."
const NO_REPORT_TEXT: String = "You went into the meeting with no report."
const GRADING_TEXT: String = "Tanaka-san is reading your report…"

@onready var _message_label: Label = %MessageLabel
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	_continue_button.pressed.connect(func() -> void: continue_pressed.emit())


## `grade_pending` is true while a submitted report is still being graded.
func show_choice(report: IncidentReport, grade_pending: bool = false) -> void:
	if not report.submitted:
		_message_label.text = NO_REPORT_TEXT
		_set_ready(true)
	elif grade_pending:
		_message_label.text = GRADING_TEXT
		_set_ready(false)
	else:
		_message_label.text = SUBMITTED_TEXT
		_set_ready(true)


func show_graded() -> void:
	_message_label.text = SUBMITTED_TEXT
	_set_ready(true)


func _set_ready(can_continue: bool) -> void:
	_continue_button.disabled = not can_continue
	_continue_button.visible = can_continue
