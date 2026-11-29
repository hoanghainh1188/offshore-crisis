extends GutTest
## Briefing -> office -> report form -> meeting flow of one run (specs/run-flow,
## specs/incident-report, specs/player-movement).

const SHORT_RUN: float = 0.5

var _run: Run


func before_each() -> void:
	GameState.reset_run()
	_run = (load("res://run/run.tscn") as PackedScene).instantiate() as Run
	var tuning: RunTuning = RunTuning.new()
	tuning.investigation_seconds = SHORT_RUN
	_run.tuning = tuning
	_run.case_seed = 42
	add_child_autofree(_run)
	await wait_process_frames(2)


func after_each() -> void:
	Input.action_release(&"move_right")
	_release_key(KEY_D)
	GameState.reset_run()


func _screen() -> Node:
	return _run.current_screen


func _press_start() -> void:
	((_screen() as BriefingScreen).get_node("%StartButton") as Button).pressed.emit()
	await wait_process_frames(2)


## Polls instead of a fixed wait so a slow first frame cannot make the test flaky.
func _wait_for_report_form() -> void:
	await wait_until(func() -> bool: return _screen() is ReportForm, 3.0)


func _wait_for_meeting() -> void:
	await wait_until(func() -> bool: return _screen().name == &"MeetingPlaceholder", 3.0)


func _form() -> ReportForm:
	return _screen() as ReportForm


func _release_key(key: Key) -> void:
	var release: InputEventKey = InputEventKey.new()
	release.keycode = key
	release.physical_keycode = key
	Input.parse_input_event(release)


func _message() -> String:
	return (_screen().get_node("%MessageLabel") as Label).text


func test_meeting_placeholder_text() -> void:
	var meeting: MeetingPlaceholder = (load("res://run/meeting/meeting_placeholder.tscn") as PackedScene).instantiate() as MeetingPlaceholder
	add_child_autofree(meeting)
	meeting.show_choice(IncidentReport.none())
	assert_eq((meeting.get_node("%TimeLabel") as Label).text, "17:00")
	assert_eq((meeting.get_node("%MessageLabel") as Label).text, "You went into the meeting with no report.")
	var texts: Dictionary[StringName, String] = {&"root_cause": "x"}
	meeting.show_choice(IncidentReport.from_sections(texts))
	assert_eq((meeting.get_node("%MessageLabel") as Label).text, "You handed in your report.")


func test_opens_on_briefing_with_no_player() -> void:
	assert_is(_screen(), BriefingScreen)
	assert_null(_run.find_child("Player", true, false), "no player on the briefing")
	assert_false(GameState.clock.is_started())


func test_clock_stays_stopped_on_briefing() -> void:
	await wait_seconds(SHORT_RUN + 0.2)
	assert_is(_screen(), BriefingScreen)
	assert_false(GameState.clock.is_started())
	assert_eq(GameState.clock.office_minutes(), RunClock.START_MINUTES)


func test_start_shows_office_with_player_at_entrance_and_clock_running() -> void:
	# No frame wait: with a 0.5 s run each frame is ~20 in-game minutes.
	((_screen() as BriefingScreen).get_node("%StartButton") as Button).pressed.emit()
	assert_is(_screen(), OfficeRoom)
	var room: OfficeRoom = _screen() as OfficeRoom
	var player: Player = room.get_node("Player") as Player
	var spawn: Marker2D = room.get_node("EntranceSpawn") as Marker2D
	assert_eq(player.position, spawn.position)
	assert_true(GameState.clock.is_running())
	assert_eq(RunClock.format_office_time(GameState.clock.office_minutes()), "09:00")
	assert_null(_run.find_child("BriefingScreen", true, false), "briefing is gone")


func test_time_up_shows_report_form_and_stops_clock() -> void:
	watch_signals(GameState.clock)
	await _press_start()
	await _wait_for_report_form()
	assert_is(_screen(), ReportForm)
	assert_eq((_screen().get_node("%TimeLabel") as Label).text, "17:00")
	assert_null(_run.find_child("OfficeRoom", true, false), "office is gone")
	assert_null(_run.find_child("MeetingPlaceholder", true, false), "no meeting before the report choice")
	assert_false(GameState.clock.is_running())
	await wait_seconds(0.2)
	assert_signal_emit_count(GameState.clock, "time_up", 1)


func test_report_form_has_no_countdown() -> void:
	await _press_start()
	await _wait_for_report_form()
	_form().section_edit(&"root_cause").insert_text_at_caret("kept")
	await wait_process_frames(2)
	var minutes: int = GameState.clock.office_minutes()
	await wait_seconds(SHORT_RUN * 3)
	assert_is(_screen(), ReportForm, "the form never ends on its own")
	assert_eq(_form().section_edit(&"root_cause").text, "kept")
	assert_eq(GameState.clock.office_minutes(), minutes)
	assert_false(GameState.clock.is_running())


func test_holding_movement_through_time_up() -> void:
	await _press_start()
	Input.action_press(&"move_right")
	# A real held key: one press, then OS repeats (echo) after the screen swap.
	var held: InputEventKey = InputEventKey.new()
	held.keycode = KEY_D
	held.physical_keycode = KEY_D
	held.unicode = "d".unicode_at(0)
	held.pressed = true
	Input.parse_input_event(held)
	await _wait_for_report_form()
	for i: int in 5:
		var echo: InputEventKey = held.duplicate() as InputEventKey
		echo.echo = true
		Input.parse_input_event(echo)
		await wait_process_frames(1)
	assert_is(_screen(), ReportForm)
	assert_null(_run.find_child("Player", true, false), "no player on the report form")
	for id: StringName in ReportFormData.SECTION_IDS:
		assert_eq(_form().section_edit(id).text, "", "held key typed nothing into %s" % id)


func test_time_up_with_dialogue_open_shows_only_the_form() -> void:
	await _press_start()
	var dialogue: DialoguePanel = _run.find_child("DialoguePanel", true, false) as DialoguePanel
	dialogue.open(&"linh")
	await _wait_for_report_form()
	assert_null(_run.find_child("DialoguePanel", true, false), "dialogue is gone")
	assert_null(_run.find_child("ArtifactViewer", true, false), "viewer is gone")
	assert_null(_run.find_child("ClueBoard", true, false), "board is gone")


func test_submit_report_shows_meeting_and_stores_it() -> void:
	await _press_start()
	await _wait_for_report_form()
	_form().section_edit(&"what_happened").insert_text_at_caret(" Wrong file. ")
	await wait_process_frames(2)
	(_form().get_node("%SubmitButton") as Button).pressed.emit()
	await _wait_for_meeting()
	assert_eq(_message(), "You handed in your report.")
	assert_eq((_screen().get_node("%TimeLabel") as Label).text, "17:00")
	assert_true(GameState.report.submitted)
	assert_eq(GameState.report.text_of(&"what_happened"), "Wrong file.")


func test_submit_nothing_shows_meeting_with_no_report() -> void:
	await _press_start()
	await _wait_for_report_form()
	(_form().get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	(_form().get_node("%ConfirmDialog") as ConfirmationDialog).confirmed.emit()
	await _wait_for_meeting()
	assert_eq(_message(), "You went into the meeting with no report.")
	assert_false(GameState.report.submitted)


func test_new_run_has_no_report() -> void:
	GameState.set_report(IncidentReport.none())
	await _press_start()
	assert_null(GameState.report, "Start clears the earlier run's report")


func test_no_case_on_the_briefing() -> void:
	assert_null(GameState.truth_sheet)


func test_start_generates_the_case_with_the_given_seed() -> void:
	await _press_start()
	assert_not_null(GameState.truth_sheet)
	assert_eq(GameState.truth_sheet.seed, 42)


func test_random_seed_when_none_is_set() -> void:
	var run: Run = (load("res://run/run.tscn") as PackedScene).instantiate() as Run
	assert_eq(run.case_seed, -1, "default is random")
	var seeds: Dictionary[int, bool] = {}
	for i: int in 5:
		seeds[run.next_case_seed()] = true
	run.free()
	assert_gt(seeds.size(), 1, "random seeds differ")
