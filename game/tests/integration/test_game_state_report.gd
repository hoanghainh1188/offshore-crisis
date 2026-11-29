extends GutTest
## GameState keeps the run's one report choice (specs/incident-report "Report choice is
## made once per run" and "Report text stays out of the log").


func before_each() -> void:
	GameState.reset_run()


func after_each() -> void:
	GameState.reset_run()


func _report(text: String) -> IncidentReport:
	var texts: Dictionary[StringName, String] = {&"what_happened": text}
	return IncidentReport.from_sections(texts)


func test_no_report_on_a_new_run() -> void:
	assert_null(GameState.report)
	assert_false(GameState.has_report_choice())


func test_first_choice_is_stored() -> void:
	var report: IncidentReport = _report("Wrong pallet shipped.")
	assert_true(GameState.set_report(report))
	assert_same(GameState.report, report)
	assert_true(GameState.has_report_choice())


func test_second_choice_is_ignored() -> void:
	var first: IncidentReport = _report("first")
	GameState.set_report(first)
	assert_false(GameState.set_report(IncidentReport.none()))
	assert_same(GameState.report, first)
	assert_true(GameState.report.submitted)


func test_null_is_refused() -> void:
	assert_false(GameState.set_report(null))
	assert_null(GameState.report)


func test_log_line_for_submitted_has_no_text() -> void:
	var line: String = ReportLog.format(_report("The pallet label was wrong."))
	assert_eq(line, "[report] submitted")
	assert_false(line.contains("pallet"))


func test_log_line_for_none() -> void:
	assert_eq(ReportLog.format(IncidentReport.none()), "[report] none")


func test_reset_run_clears_the_report() -> void:
	GameState.set_report(_report("x"))
	GameState.reset_run()
	assert_null(GameState.report)


func test_start_case_clears_the_report() -> void:
	GameState.set_report(IncidentReport.none())
	GameState.start_case(42)
	assert_null(GameState.report)
	assert_true(GameState.set_report(_report("new run")))
