extends GutTest
## Report form data (specs/incident-report "Report form has four sections" and the limit).

const FIXTURES: String = "res://tests/fixtures/report/"


func _load_error(file: String) -> String:
	assert_null(ReportFormData.load_from(FIXTURES + file), "%s must be refused" % file)
	assert_string_contains(ReportFormData.last_error, file, "error names the file")
	assert_push_error(file)
	return ReportFormData.last_error


func test_shipped_file_loads_in_order() -> void:
	var data: ReportFormData = ReportFormData.load_from(ReportFormData.DEFAULT_PATH)
	assert_not_null(data, ReportFormData.last_error)
	var ids: Array[StringName] = []
	var terms: Array[String] = []
	var meanings: Array[String] = []
	for section: ReportFormData.Section in data.sections:
		ids.append(section.id)
		terms.append(section.term)
		meanings.append(section.meaning)
	assert_eq(ids, ReportFormData.SECTION_IDS)
	assert_eq(terms, ["事象", "原因", "対策", "再発防止"] as Array[String])
	assert_eq(meanings, ["What happened", "Root cause", "Immediate fix", "Prevention"] as Array[String])
	assert_eq(data.max_chars_per_section, 600)
	assert_string_contains(data.instruction, "English")


func test_label_joins_term_and_meaning() -> void:
	var data: ReportFormData = ReportFormData.load_from(ReportFormData.DEFAULT_PATH)
	assert_eq(data.sections[0].label(), "事象 What happened")


func test_other_limit_and_label_load() -> void:
	var data: ReportFormData = ReportFormData.load_from(FIXTURES + "limit_300.json")
	assert_not_null(data, ReportFormData.last_error)
	assert_eq(data.max_chars_per_section, 300)
	assert_eq(data.sections[0].label(), "事象 Incident")


func test_three_sections_refused() -> void:
	assert_string_contains(_load_error("three_sections.json"), "four sections")


func test_duplicate_id_refused() -> void:
	_load_error("duplicate_id.json")


func test_zero_limit_refused() -> void:
	assert_string_contains(_load_error("zero_limit.json"), "max_chars_per_section")


func test_missing_file_refused() -> void:
	_load_error("no_such_file.json")
