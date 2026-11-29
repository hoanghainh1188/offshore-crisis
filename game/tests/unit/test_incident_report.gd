extends GutTest
## The stored report choice (specs/incident-report "Player can submit the report" and
## "Player can submit nothing").


func _texts(what: String, cause: String, fix: String, prevent: String) -> Dictionary[StringName, String]:
	return {
		&"what_happened": what, &"root_cause": cause,
		&"immediate_fix": fix, &"prevention": prevent,
	}


func test_from_sections_trims_and_keeps_all_ids() -> void:
	var report: IncidentReport = IncidentReport.from_sections(_texts("  Wrong data.\n", "", " Cause ", "\n"))
	assert_true(report.submitted)
	assert_eq(report.sections.keys(), ReportFormData.SECTION_IDS as Array)
	assert_eq(report.text_of(&"what_happened"), "Wrong data.")
	assert_eq(report.text_of(&"root_cause"), "")
	assert_eq(report.text_of(&"immediate_fix"), "Cause")
	assert_eq(report.text_of(&"prevention"), "")


func test_from_sections_fills_missing_ids() -> void:
	var partial: Dictionary[StringName, String] = {&"root_cause": "x"}
	var report: IncidentReport = IncidentReport.from_sections(partial)
	assert_eq(report.sections.size(), 4)
	assert_eq(report.text_of(&"what_happened"), "")
	assert_eq(report.text_of(&"root_cause"), "x")


func test_multiline_text_kept_inside() -> void:
	var report: IncidentReport = IncidentReport.from_sections(_texts("", "line one\nline two", "", ""))
	assert_eq(report.text_of(&"root_cause"), "line one\nline two")


func test_none_has_no_text() -> void:
	var report: IncidentReport = IncidentReport.none()
	assert_false(report.submitted)
	assert_eq(report.sections.size(), 0)
	assert_eq(report.text_of(&"what_happened"), "")


func test_blank_check() -> void:
	assert_true(IncidentReport.is_blank(_texts("", "", "", "")))
	assert_true(IncidentReport.is_blank(_texts("  ", "\n\n", " \t ", "")))
	assert_false(IncidentReport.is_blank(_texts("", "", "", " a ")))
