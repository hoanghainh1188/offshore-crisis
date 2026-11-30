extends GutTest
## Meeting screen while the report is graded (specs/incident-report "Screen after the
## report choice", specs/report-grading "When a grade request is sent").

const SHORT_RUN: float = 0.3
const URL: String = "http://backend.test/grade-report"

var _run: Run
var _fake: FakeTransport
var _saved_config: AIConfig


func before_each() -> void:
	_saved_config = GameState.ai_config
	GameState.reset_run()
	var config: AIConfig = AIConfig.new()
	config.grade_url = URL
	GameState.ai_config = config
	_fake = FakeTransport.new()
	AIClient.set_transport(_fake)
	_run = (load("res://run/run.tscn") as PackedScene).instantiate() as Run
	var tuning: RunTuning = RunTuning.new()
	tuning.investigation_seconds = SHORT_RUN
	_run.tuning = tuning
	_run.case_seed = 42
	add_child_autofree(_run)
	await wait_process_frames(2)
	((_run.current_screen as BriefingScreen).get_node("%StartButton") as Button).pressed.emit()
	await wait_until(func() -> bool: return _run.current_screen is ReportForm, 3.0)


func after_each() -> void:
	GameState.ai_config = _saved_config
	AIClient.set_transport(HttpTransport.new())
	GameState.reset_run()


func _form() -> ReportForm:
	return _run.current_screen as ReportForm


func _message() -> String:
	return (_run.current_screen.get_node("%MessageLabel") as Label).text


func _wait_for_meeting() -> void:
	await wait_until(func() -> bool: return _run.current_screen is MeetingPlaceholder, 3.0)


func _submit_report() -> void:
	_form().section_edit(&"root_cause").insert_text_at_caret("The ticket said calendar month.")
	await wait_process_frames(2)
	(_form().get_node("%SubmitButton") as Button).pressed.emit()
	await _wait_for_meeting()


func test_meeting_waits_for_the_grade() -> void:
	await _submit_report()
	var minutes: int = GameState.clock.office_minutes()
	assert_eq((_run.current_screen.get_node("%TimeLabel") as Label).text, "17:00")
	assert_eq(_message(), "Tanaka-san is reading your report…")
	assert_eq(_fake.requests.size(), 1)
	assert_null(GameState.grade)
	await wait_seconds(0.3)
	assert_eq(GameState.clock.office_minutes(), minutes, "the clock does not run")
	_fake.answer_last(200, GradeFixtures.grade_body())
	await wait_process_frames(2)
	assert_eq(_message(), "You handed in your report.")
	assert_eq(GameState.grade.source, GradeResult.SOURCE_AI)


func test_submit_nothing_shows_its_line_at_once_and_sends_nothing() -> void:
	(_form().get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	(_form().get_node("%ConfirmDialog") as ConfirmationDialog).confirmed.emit()
	await _wait_for_meeting()
	assert_eq(_message(), "You went into the meeting with no report.")
	await wait_process_frames(2)
	assert_eq(_fake.requests.size(), 0)
	assert_null(GameState.grade)
	assert_null(_run.grader)


func test_no_backend_shows_the_handed_in_line_at_once() -> void:
	GameState.ai_config = AIConfig.new()
	await _submit_report()
	assert_eq(_message(), "You handed in your report.")
	assert_eq(_fake.requests.size(), 0)
	assert_eq(GameState.grade.source, GradeResult.SOURCE_KEYWORDS)
