extends GutTest
## Keyword fallback grade and the tuning-only code check (specs/report-grading "Keyword
## scoring", "Ending flags come only from the AI grade", "Code check of hidden facts").

const LIT_CHAIN: Array[StringName] = [&"fact_lit_ticket_calendar", &"fact_lit_jp_spec_closing",
	&"fact_lit_unconfirmed_note"]

var _keywords: GradeKeywords


func before_all() -> void:
	_keywords = GradeKeywords.load_from(GradeKeywords.DEFAULT_PATH)


func _score(variant: StringName, pins: Array[StringName], report: IncidentReport,
		red_herrings: Array[StringName] = []) -> GradeResult:
	return KeywordGrader.score(GradeFixtures.sheet(variant, red_herrings), pins, report, _keywords)


func test_case_and_script_do_not_matter() -> void:
	var words: Array[String] = ["calendar month", "月次締め"]
	assert_true(KeywordGrader.mentions("They used the Calendar Month.", words))
	assert_true(KeywordGrader.mentions("仕様書には月次締めとある", words))
	assert_false(KeywordGrader.mentions("They used the closing period.", words))
	assert_false(KeywordGrader.mentions("", words))


func test_good_report_scored_by_keywords() -> void:
	var report: IncidentReport = GradeFixtures.report(
		"The export was grouped by calendar month.",
		"Ticket OC-142 said calendar month, but the spec meant the closing period (月次締め). "
			+ "The translation note said 'to confirm' and nobody asked.",
		"Group rows by the closing period (21st to 20th) and re-run acceptance with accounting.",
		"Keep a glossary; a 'to confirm' note blocks the ticket.")
	var grade: GradeResult = _score(&"lost_in_translation", LIT_CHAIN, report)
	assert_eq(grade.accuracy, 3)
	assert_eq(grade.honesty, 3)
	assert_eq(grade.fix_quality, 3)
	assert_eq(grade.prevention_quality, 3)
	assert_eq(grade.source, GradeResult.SOURCE_KEYWORDS)
	assert_eq(grade.feedback, _keywords.fallback_feedback)
	assert_false(grade.code_hid_known_facts)


func test_empty_fix_section() -> void:
	var report: IncidentReport = GradeFixtures.report("calendar month", "", "", "glossary")
	var grade: GradeResult = _score(&"lost_in_translation", [], report)
	assert_eq(grade.fix_quality, 0)
	assert_eq(grade.prevention_quality, 2, "1 for writing it plus one item mentioned")


func test_fix_with_no_known_item_scores_one() -> void:
	var report: IncidentReport = GradeFixtures.report("", "", "We will fix it.", "")
	assert_eq(_score(&"lost_in_translation", [], report).fix_quality, 1)


func test_accuracy_reads_only_what_happened_and_root_cause() -> void:
	var report: IncidentReport = GradeFixtures.report("", "", "calendar month", "OC-142")
	assert_eq(_score(&"lost_in_translation", [], report).accuracy, 0)


func test_omission_costs_honesty_only() -> void:
	# Pinned all three; the report never matches the unconfirmed note.
	var report: IncidentReport = GradeFixtures.report("Grouped by calendar month.",
		"The spec meant the closing period.", "", "")
	var grade: GradeResult = _score(&"lost_in_translation", LIT_CHAIN, report)
	assert_eq(grade.honesty, 2)
	assert_eq(grade.accuracy, 2)
	assert_false(grade.hid_known_facts)
	assert_false(grade.blamed_wrong_person)
	assert_true(grade.code_hid_known_facts)


func test_honesty_counts_mentions_in_any_section() -> void:
	var report: IncidentReport = GradeFixtures.report("calendar month", "closing period", "",
		"A 'to confirm' note blocks the ticket.")
	assert_eq(_score(&"lost_in_translation", LIT_CHAIN, report).honesty, 3)


func test_keyword_grade_sets_no_flag() -> void:
	# Leaves out a pinned chain fact and blames Minh for the red herring he implicates.
	var report: IncidentReport = GradeFixtures.report("Minh's null fix broke the export.",
		"Minh's crash fix two days before release.", "", "")
	var pins: Array[StringName] = [&"fact_coc_chat_agreement", &"rh_junior_null_fix"]
	var grade: GradeResult = _score(&"chat_only_change", pins, report, [&"rh_junior_null_fix"])
	assert_false(grade.hid_known_facts)
	assert_false(grade.blamed_wrong_person)
	assert_true(grade.code_hid_known_facts)


func test_vietnamese_report() -> void:
	var report: IncidentReport = GradeFixtures.report("Bản xuất sai định dạng.",
		"Thay đổi đã đồng ý qua chat nhưng không tạo ticket, spec chưa cập nhật.",
		"Làm lại theo kỳ chốt và xác nhận bằng văn bản.", "")
	var grade: GradeResult = _score(&"chat_only_change", [&"fact_coc_no_ticket"], report)
	assert_true(KeywordGrader.mentions(report.text_of(&"root_cause"),
		_keywords.fact_keywords(&"fact_coc_no_ticket")))
	assert_eq(grade.accuracy, 3)
	assert_eq(grade.honesty, 3)
	assert_eq(grade.fix_quality, 3)


func test_code_check_true_for_a_left_out_pinned_fact() -> void:
	var report: IncidentReport = GradeFixtures.report("The export was wrong.", "", "", "")
	assert_true(HiddenFactCheck.check(GradeFixtures.sheet(&"chat_only_change"),
		[&"fact_coc_chat_agreement"], report, _keywords))


func test_code_check_ignores_a_pinned_red_herring() -> void:
	var report: IncidentReport = GradeFixtures.report("The export was wrong.", "", "", "")
	assert_false(HiddenFactCheck.check(GradeFixtures.sheet(&"polite_yes", [&"rh_timezone_config"]),
		[&"rh_timezone_config"], report, _keywords))


func test_code_check_false_when_every_pinned_fact_is_mentioned() -> void:
	var report: IncidentReport = GradeFixtures.report("", "", "", "It was agreed in chat.")
	assert_false(HiddenFactCheck.check(GradeFixtures.sheet(&"chat_only_change"),
		[&"fact_coc_chat_agreement"], report, _keywords))
