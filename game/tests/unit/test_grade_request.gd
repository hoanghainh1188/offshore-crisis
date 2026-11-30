extends GutTest
## Body of POST /grade-report (specs/report-grading "Grade request content").


func _polite_yes_request() -> Dictionary:
	var sheet: TruthSheet = GradeFixtures.sheet(&"polite_yes", [&"rh_csv_encoding"])
	var revealed: Array[StringName] = [&"fact_py_hai_recorded", &"rh_csv_encoding"]
	var board: ClueBoardState = GradeFixtures.board([&"fact_py_hai_recorded"], revealed)
	var report: IncidentReport = GradeFixtures.report("  Wrong export.  ", "Read はい as yes.", "", "Ask yes/no.")
	return GradeRequest.build(sheet, revealed, board, report)


func test_request_from_the_run() -> void:
	var body: Dictionary = _polite_yes_request()
	assert_eq(body["template_id"], "wrong_delivery")
	assert_eq(body["variant_id"], "polite_yes")
	assert_eq(body["red_herring_ids"], ["rh_csv_encoding"])
	assert_eq(body["revealed_fact_ids"], ["fact_py_hai_recorded", "rh_csv_encoding"])
	assert_eq(body["pinned_fact_ids"], ["fact_py_hai_recorded"])


func test_exactly_six_fields_and_four_trimmed_sections() -> void:
	var body: Dictionary = _polite_yes_request()
	var keys: Array = body.keys()
	keys.sort()
	assert_eq(keys, ["pinned_fact_ids", "red_herring_ids", "report", "revealed_fact_ids",
		"template_id", "variant_id"])
	assert_eq(body["report"], {"what_happened": "Wrong export.", "root_cause": "Read はい as yes.",
		"immediate_fix": "", "prevention": "Ask yes/no."})


func test_pins_keep_pin_order_and_reveals_keep_reveal_order() -> void:
	var sheet: TruthSheet = GradeFixtures.sheet(&"lost_in_translation")
	var revealed: Array[StringName] = [&"fact_lit_unconfirmed_note", &"fact_lit_ticket_calendar",
		&"fact_lit_jp_spec_closing"]
	var board: ClueBoardState = GradeFixtures.board([&"fact_lit_jp_spec_closing",
		&"fact_lit_unconfirmed_note"], revealed)
	var body: Dictionary = GradeRequest.build(sheet, revealed, board, GradeFixtures.report("a", "", "", ""))
	assert_eq(body["revealed_fact_ids"], ["fact_lit_unconfirmed_note", "fact_lit_ticket_calendar",
		"fact_lit_jp_spec_closing"])
	assert_eq(body["pinned_fact_ids"], ["fact_lit_jp_spec_closing", "fact_lit_unconfirmed_note"])


func test_no_other_run_data() -> void:
	var text: String = JSON.stringify(_polite_yes_request())
	assert_false(text.contains("defensive"), "no attitudes")
	assert_false(text.contains("npc:linh"), "no knowledge holders")
	assert_false(text.contains("approved)"), "no fact text")
	assert_false(text.contains("seed"))
