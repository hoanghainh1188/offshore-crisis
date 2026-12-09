extends GutTest
## Unit tests for ending resolution, priority order, thresholds, copy data, and logging
## (specs/endings).

const THRESHOLDS_PATH: String = "res://run/ending/ending_thresholds.tres"
const COPY_PATH: String = "res://run/ending/endings_data.json"

var _thresholds: EndingThresholds


func before_all() -> void:
	_thresholds = load(THRESHOLDS_PATH) as EndingThresholds


func _grade(accuracy: int, honesty: int, fix: int, prevention: int,
		wrong_person: bool = false, hid: bool = false,
		source: StringName = GradeResult.SOURCE_AI) -> GradeResult:
	var result: GradeResult = GradeResult.new()
	result.source = source
	result.accuracy = accuracy
	result.honesty = honesty
	result.fix_quality = fix
	result.prevention_quality = prevention
	result.blamed_wrong_person = wrong_person
	result.hid_known_facts = hid
	result.feedback = "Feedback."
	return result


func _submitted_report() -> IncidentReport:
	var sections: Dictionary[StringName, String] = {&"root_cause": "Summary."}
	return IncidentReport.from_sections(sections)


func test_thresholds_resource_loads_with_defaults() -> void:
	assert_not_null(_thresholds)
	assert_eq(_thresholds.trust_min_accuracy, 2)
	assert_eq(_thresholds.trust_min_honesty, 3)
	assert_eq(_thresholds.trust_min_solution_sum, 4)
	assert_eq(_thresholds.escalation_max_accuracy, 1)


func test_no_report_is_escalation() -> void:
	assert_eq(EndingResolver.resolve(IncidentReport.none(), null, _thresholds),
		EndingResolver.ESCALATION)
	assert_eq(EndingResolver.resolve(null, null, _thresholds),
		EndingResolver.ESCALATION)


func test_hid_known_facts_is_cover_up_even_when_wrong_person_also_true() -> void:
	var report: IncidentReport = _submitted_report()
	# Cover-up beats Wrong Culprit and even high scores.
	assert_eq(EndingResolver.resolve(report, _grade(3, 3, 3, 3, false, true), _thresholds),
		EndingResolver.COVER_UP)
	assert_eq(EndingResolver.resolve(report, _grade(0, 0, 0, 0, true, true), _thresholds),
		EndingResolver.COVER_UP)


func test_blamed_wrong_person_is_wrong_culprit() -> void:
	var report: IncidentReport = _submitted_report()
	assert_eq(EndingResolver.resolve(report, _grade(3, 3, 3, 3, true, false), _thresholds),
		EndingResolver.WRONG_CULPRIT)
	# Beats accuracy <= 1 Escalation too, giving the more specific lesson.
	assert_eq(EndingResolver.resolve(report, _grade(1, 3, 3, 3, true, false), _thresholds),
		EndingResolver.WRONG_CULPRIT)


func test_low_accuracy_is_escalation() -> void:
	var report: IncidentReport = _submitted_report()
	assert_eq(EndingResolver.resolve(report, _grade(1, 3, 3, 3), _thresholds),
		EndingResolver.ESCALATION)
	assert_eq(EndingResolver.resolve(report, _grade(0, 3, 3, 3), _thresholds),
		EndingResolver.ESCALATION)


func test_trust_restored_when_bar_met() -> void:
	var report: IncidentReport = _submitted_report()
	assert_eq(EndingResolver.resolve(report, _grade(2, 3, 2, 2), _thresholds),
		EndingResolver.TRUST_RESTORED)
	assert_eq(EndingResolver.resolve(report, _grade(3, 3, 1, 3), _thresholds),
		EndingResolver.TRUST_RESTORED)


func test_middle_band_is_follow_up_required() -> void:
	var report: IncidentReport = _submitted_report()
	# Accuracy >= 2, no flags, but honesty < 3 or fix + prevention < 4.
	assert_eq(EndingResolver.resolve(report, _grade(2, 2, 3, 3), _thresholds),
		EndingResolver.FOLLOW_UP_REQUIRED)
	assert_eq(EndingResolver.resolve(report, _grade(3, 3, 2, 1), _thresholds),
		EndingResolver.FOLLOW_UP_REQUIRED)


func test_every_ending_has_title_and_summary_in_data() -> void:
	var copy: EndingCopy = EndingCopy.load_from(COPY_PATH)
	assert_not_null(copy, EndingCopy.last_error)
	for ending_id: StringName in EndingResolver.ALL:
		var entry: Dictionary = copy.entry_for(ending_id)
		assert_false((entry.get("title", "") as String).strip_edges().is_empty(),
			"%s needs title" % ending_id)
		assert_false((entry.get("summary", "") as String).strip_edges().is_empty(),
			"%s needs summary" % ending_id)


func test_log_line_format_has_no_report_text() -> void:
	assert_eq(EndingResolver.log_line(EndingResolver.TRUST_RESTORED, _grade(3, 3, 3, 3)),
		"[ending] id=trust_restored source=ai")
	assert_eq(EndingResolver.log_line(EndingResolver.FOLLOW_UP_REQUIRED,
		_grade(2, 2, 2, 1, false, false, GradeResult.SOURCE_KEYWORDS)),
		"[ending] id=follow_up_required source=keywords")
	assert_eq(EndingResolver.log_line(EndingResolver.ESCALATION, null),
		"[ending] id=escalation source=none")
