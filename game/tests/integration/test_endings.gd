extends GutTest
## Integration tests for MeetingPlaceholder -> EndingScreen -> New case flow
## (specs/endings, specs/incident-report).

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


func _submit_report() -> void:
	(_run.current_screen as ReportForm).section_edit(&"root_cause").insert_text_at_caret("Summary.")
	await wait_process_frames(2)
	(_run.current_screen.get_node("%SubmitButton") as Button).pressed.emit()
	await wait_until(func() -> bool: return _run.current_screen is MeetingPlaceholder, 3.0)


func _continue_to_ending() -> void:
	var btn: Button = _run.current_screen.get_node("%ContinueButton") as Button
	assert_false(btn.disabled)
	assert_true(btn.visible)
	btn.pressed.emit()
	await wait_until(func() -> bool: return _run.current_screen is EndingScreen, 3.0)


func test_continue_waits_for_grade_then_opens_graded_ending() -> void:
	# Reveal 1 chain fact so missed facts has the remaining chain facts.
	var first_fact: CaseTemplate.Fact = GameState.truth_sheet.chain[0]
	GameState.reveal_fact(first_fact.id)
	await _submit_report()
	var btn: Button = _run.current_screen.get_node("%ContinueButton") as Button
	assert_true(btn.disabled or not btn.visible, "Continue must wait while grading is pending")

	_fake.answer_last(200, GradeFixtures.grade_body(
		3, 3, 2, 2, false, false, "Clear and honest report."))
	await wait_process_frames(2)
	await _continue_to_ending()

	var ending: EndingScreen = _run.current_screen as EndingScreen
	assert_eq((ending.get_node("%TitleLabel") as Label).text, "Trust Restored")
	assert_string_contains((ending.get_node("%ScoresLabel") as Label).text, "3/3")
	assert_string_contains((ending.get_node("%FeedbackLabel") as Label).text, "Clear and honest report.")
	assert_false((ending.get_node("%FeedbackLabel") as Label).text.contains("Graded offline"))
	assert_false((ending.get_node("%BlameNoteLabel") as Label).visible)
	var missed: String = (ending.get_node("%MissedLabel") as Label).text
	assert_false(missed.contains(first_fact.text), "revealed fact is not listed as missed")
	assert_string_contains(missed, GameState.truth_sheet.chain[1].text)
	var truth: String = (ending.get_node("%TruthLabel") as Label).text
	assert_string_contains(truth, GameState.truth_sheet.root_cause_description)
	assert_string_contains(truth, first_fact.text)


func test_keyword_grade_marks_graded_offline_and_all_facts_found() -> void:
	GameState.ai_config = AIConfig.new()
	for fact: CaseTemplate.Fact in GameState.truth_sheet.chain:
		GameState.reveal_fact(fact.id)
	await _submit_report()
	await _continue_to_ending()
	var ending: EndingScreen = _run.current_screen as EndingScreen
	assert_string_contains((ending.get_node("%FeedbackLabel") as Label).text, "Graded offline")
	assert_string_contains((ending.get_node("%MissedLabel") as Label).text, "every key fact")


func test_cover_up_with_both_flags_shows_not_to_blame_note() -> void:
	await _submit_report()
	_fake.answer_last(200, GradeFixtures.grade_body(
		3, 0, 2, 2, true, true, "Facts were omitted and someone innocent was blamed."))
	await wait_process_frames(2)
	await _continue_to_ending()
	var ending: EndingScreen = _run.current_screen as EndingScreen
	assert_eq((ending.get_node("%TitleLabel") as Label).text, "Cover-up")
	var blame_note: Label = ending.get_node("%BlameNoteLabel") as Label
	assert_true(blame_note.visible)
	assert_string_contains(blame_note.text, "also wrongly blamed")
	assert_false((ending.get_node("%TruthLabel") as Label).text.contains(
		String(GameState.truth_sheet.root_cause_id)), "no developer id shown to player")


func test_wrong_culprit_shows_blame_note_and_not_to_blame() -> void:
	await _submit_report()
	_fake.answer_last(200, GradeFixtures.grade_body(
		3, 3, 2, 2, true, false, "Blamed someone who followed the spec."))
	await wait_process_frames(2)
	await _continue_to_ending()
	var ending: EndingScreen = _run.current_screen as EndingScreen
	assert_eq((ending.get_node("%TitleLabel") as Label).text, "Wrong Culprit")
	var blame_note: Label = ending.get_node("%BlameNoteLabel") as Label
	assert_true(blame_note.visible)
	assert_string_contains(blame_note.text, "Not to blame:")
	assert_false(blame_note.text.contains("also wrongly blamed"))


func test_no_report_opens_escalation_and_new_case_resets_run() -> void:
	(_run.current_screen.get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	(_run.current_screen.get_node("%ConfirmDialog") as ConfirmationDialog).confirmed.emit()
	await wait_until(func() -> bool: return _run.current_screen is MeetingPlaceholder, 3.0)
	await _continue_to_ending()

	var ending: EndingScreen = _run.current_screen as EndingScreen
	assert_eq((ending.get_node("%TitleLabel") as Label).text, "Escalation")
	assert_string_contains((ending.get_node("%ScoresLabel") as Label).text, "No report")

	(ending.get_node("%NewCaseButton") as Button).pressed.emit()
	await wait_until(func() -> bool: return _run.current_screen is BriefingScreen, 3.0)
	assert_null(GameState.grade)
	assert_null(GameState.report)
	assert_eq(GameState.revealed_fact_ids.size(), 0)
	assert_null(GameState.truth_sheet)


func test_ending_screen_fits_640x360_with_longest_content() -> void:
	await _submit_report()
	var long_feedback: String = "A".repeat(600)
	_fake.answer_last(200, GradeFixtures.grade_body(3, 0, 2, 2, true, true, long_feedback))
	await wait_process_frames(2)
	await _continue_to_ending()
	var ending: EndingScreen = _run.current_screen as EndingScreen
	ending.size = Vector2(640, 360)
	await wait_process_frames(2)
	var btn_rect: Rect2 = (ending.get_node("%NewCaseButton") as Button).get_global_rect()
	assert_lte(btn_rect.end.y, 360.0, "New case button stays inside 640x360 height")
	assert_lte(btn_rect.end.x, 640.0, "New case button stays inside 640x360 width")
	var scroll: ScrollContainer = ending.get_node("Margin/Column/Card/Scroll") as ScrollContainer
	assert_lte(scroll.size.x, 640.0, "ScrollContainer fits 640px width")
