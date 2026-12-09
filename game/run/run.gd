class_name Run
extends Node
## Main scene. Runs one case as a sequence of screens: briefing -> office -> report form ->
## meeting (specs/run-flow, specs/incident-report, specs/report-grading). Swaps child screens instead of change_scene_to_file() so the whole
## flow also works inside GUT.

const BRIEFING_SCENE: PackedScene = preload("res://run/briefing/briefing_screen.tscn")
const OFFICE_SCENE: PackedScene = preload("res://office/office_room.tscn")
const REPORT_SCENE: PackedScene = preload("res://report/report_form.tscn")
const MEETING_SCENE: PackedScene = preload("res://run/meeting/meeting_placeholder.tscn")
const ENDING_SCENE: PackedScene = preload("res://run/ending/ending_screen.tscn")
const ENDING_THRESHOLDS: EndingThresholds = preload("res://run/ending/ending_thresholds.tres")
const ENDING_COPY_PATH: String = "res://run/ending/endings_data.json"

@export var tuning: RunTuning = preload("res://run/run_tuning.tres")
## Seed for this run's case. -1 picks a random seed; tests set a fixed one.
@export var case_seed: int = -1

## The screen currently shown; exactly one at a time.
var current_screen: Node
## Grades the submitted report; null before the report choice or after "no report".
var grader: ReportGrader = null


func _ready() -> void:
	_show_briefing()


func _show_briefing() -> void:
	var briefing: BriefingScreen = BRIEFING_SCENE.instantiate() as BriefingScreen
	briefing.start_pressed.connect(_on_start_pressed, CONNECT_ONE_SHOT)
	_show(briefing)


func _on_start_pressed() -> void:
	# The case exists before the office does, so the office can read it in _ready().
	GameState.start_case(next_case_seed())
	_show(OFFICE_SCENE.instantiate())
	# Connect before start(): a zero-length countdown expires inside start().
	GameState.clock.time_up.connect(_on_time_up, CONNECT_ONE_SHOT)
	GameState.clock.start(tuning.investigation_seconds)


func next_case_seed() -> int:
	if case_seed >= 0:
		return case_seed
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	# Non-negative and short enough for a playtester to read out of the log.
	return rng.randi_range(0, 999_999)


func _on_time_up() -> void:
	# Deferred: time_up fires from GameState._process; swap outside that call. Instantiate
	# inside the deferred call so nothing leaks if Run is freed first.
	_show_report_form.call_deferred()


func _show_report_form() -> void:
	var form: ReportForm = REPORT_SCENE.instantiate() as ReportForm
	form.report_chosen.connect(_on_report_chosen, CONNECT_ONE_SHOT)
	_show(form)


func _on_report_chosen(report: IncidentReport) -> void:
	if not GameState.set_report(report):
		return
	# Deferred: the form emits from its own button handler; free it outside that call.
	_show_meeting.call_deferred(report)


func _show_meeting(report: IncidentReport) -> void:
	# The run may have been reset in the frame before this deferred call.
	if GameState.report != report:
		return
	var meeting: MeetingPlaceholder = MEETING_SCENE.instantiate() as MeetingPlaceholder
	_show(meeting)
	meeting.continue_pressed.connect(_show_ending.call_deferred, CONNECT_ONE_SHOT)
	if not report.submitted:
		meeting.show_choice(report)
		return
	meeting.show_choice(report, true)
	# Outlives screen swaps; the keyword fallback may finish inside start().
	grader = ReportGrader.new()
	grader.name = &"ReportGrader"
	add_child(grader)
	grader.grade_ready.connect(func(_grade: GradeResult) -> void:
		if is_instance_valid(meeting):
			meeting.show_graded(), CONNECT_ONE_SHOT)
	grader.start(report)


func _show_ending() -> void:
	if grader != null:
		grader.queue_free()
		grader = null
	var ending_id: StringName = EndingResolver.resolve(
		GameState.report, GameState.grade, ENDING_THRESHOLDS)
	print(EndingResolver.log_line(ending_id, GameState.grade))
	var ending: EndingScreen = ENDING_SCENE.instantiate() as EndingScreen
	_show(ending)
	ending.populate(ending_id, EndingCopy.load_from(ENDING_COPY_PATH),
		GameState.truth_sheet, GameState.case_template(), GameState.revealed_fact_ids,
		GameState.report, GameState.grade)
	ending.new_case_pressed.connect(_on_new_case_pressed.call_deferred, CONNECT_ONE_SHOT)


func _on_new_case_pressed() -> void:
	GameState.reset_run()
	_show_briefing()


func _show(screen: Node) -> void:
	if current_screen != null:
		remove_child(current_screen)
		current_screen.queue_free()
	current_screen = screen
	add_child(screen)
