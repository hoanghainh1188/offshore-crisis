extends GutTest
## The game's own check of a grade reply (specs/report-grading "Grade reply is checked").


func _response(status: int, value: Variant) -> AIResponse:
	var raw: String = value if typeof(value) == TYPE_STRING else JSON.stringify(value)
	return AIResponse.from_response(HTTPRequest.RESULT_SUCCESS, status, raw.to_utf8_buffer())


func _grade(body: Dictionary) -> GradeResult:
	return GradeReplyCheck.check(_response(200, body))


func _reason(status: int, value: Variant) -> String:
	return GradeReplyCheck.failure_reason(_response(status, value))


func test_valid_reply() -> void:
	var grade: GradeResult = _grade(GradeFixtures.grade_body(2, 3, 2, 1, false, false, "  Clear report. "))
	assert_not_null(grade)
	assert_eq([grade.accuracy, grade.honesty, grade.fix_quality, grade.prevention_quality], [2, 3, 2, 1])
	assert_eq(typeof(grade.accuracy), TYPE_INT)
	assert_false(grade.blamed_wrong_person)
	assert_false(grade.hid_known_facts)
	assert_eq(grade.feedback, "Clear report.")
	assert_eq(grade.source, GradeResult.SOURCE_AI)
	assert_eq(_reason(200, GradeFixtures.grade_body()), "")


func test_flags_are_kept() -> void:
	var grade: GradeResult = _grade(GradeFixtures.grade_body(1, 0, 0, 0, true, true))
	assert_true(grade.blamed_wrong_person)
	assert_true(grade.hid_known_facts)


func test_scores_out_of_range_or_not_whole() -> void:
	for bad: Variant in [5, -1, 4, 1.5, "2", null, true]:
		assert_null(_grade(GradeFixtures.grade_body(bad)), "accuracy %s" % str(bad))
		assert_eq(_reason(200, GradeFixtures.grade_body(bad)), "bad_shape")
	assert_null(_grade(GradeFixtures.grade_body(2, -1)))
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 1.5)))


func test_flags_must_be_booleans() -> void:
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, "false")))
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, "false")))
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, 0)))


func test_feedback_length() -> void:
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, false, "")))
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, false, "   ")))
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, false, "x".repeat(601))))
	assert_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, false, 7)))
	assert_not_null(_grade(GradeFixtures.grade_body(2, 3, 2, 1, false, false, "x".repeat(600))))


func test_extra_or_missing_field() -> void:
	var extra: Dictionary = GradeFixtures.grade_body()
	extra["grade"]["ending"] = "trust_restored"
	assert_null(_grade(extra))
	var missing: Dictionary = GradeFixtures.grade_body()
	missing["grade"].erase("feedback")
	assert_null(_grade(missing))
	assert_null(_grade({"ok": true, "grade": "great"}))
	assert_null(_grade({"ok": true}))


func test_failed_responses_keep_their_reason() -> void:
	assert_eq(_reason(200, {"ok": false, "error": "bad_request"}), "bad_request")
	assert_eq(_reason(200, "<html>"), "bad_json")
	assert_eq(_reason(502, {"ok": false, "error": "bad_model_output"}), "http_502:bad_model_output")
	assert_eq(_reason(400, {"ok": false, "error": "bad_request"}), "http_400:bad_request")
	assert_null(GradeReplyCheck.check(_response(502, {"ok": false, "error": "bad_model_output"})))
