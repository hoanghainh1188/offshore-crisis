extends GutTest
## Keyword data for the fallback grade (specs/report-grading "Keyword matching").

var _keywords: GradeKeywords
var _raw: Dictionary
var _template: CaseTemplate


func before_all() -> void:
	_keywords = GradeKeywords.load_from(GradeKeywords.DEFAULT_PATH)
	_raw = JSON.parse_string(FileAccess.get_file_as_string(GradeKeywords.DEFAULT_PATH))
	_template = CaseTemplateLoader.new().load_template("res://case/templates/wrong_delivery.json")


func test_file_loads_with_a_fallback_line() -> void:
	assert_not_null(_keywords, GradeKeywords.last_error)
	assert_false(_keywords.fallback_feedback.strip_edges().is_empty())


func test_every_chain_fact_has_keywords_and_a_vietnamese_one() -> void:
	for variant: CaseTemplate.Variant in _template.variants:
		for fact: CaseTemplate.Fact in variant.chain:
			assert_false(_keywords.fact_keywords(fact.id).is_empty(), "%s has keywords" % fact.id)
			assert_true(_has_vi(_raw["facts"].get(String(fact.id))), "%s has a Vietnamese keyword" % fact.id)


func test_every_fix_and_prevention_item_has_keywords_and_a_vietnamese_one() -> void:
	for variant: CaseTemplate.Variant in _template.variants:
		var id: String = String(variant.id)
		assert_eq(_keywords.fix_keywords(variant.id).size(), variant.fixes.size(), "%s fixes" % id)
		assert_eq(_keywords.prevention_keywords(variant.id).size(), variant.prevention.size(),
			"%s prevention" % id)
		for group: String in ["fixes", "prevention"]:
			var items: Array = _raw[group].get(id, [])
			for i: int in items.size():
				assert_true(_has_vi(items[i]), "%s %s[%d] has a Vietnamese keyword" % [id, group, i])
		for list: Array[String] in _keywords.fix_keywords(variant.id) + _keywords.prevention_keywords(variant.id):
			assert_false(list.is_empty())


func test_missing_vietnamese_is_rejected() -> void:
	var path: String = "user://grade_keywords_no_vi.json"
	var bad: Dictionary = _raw.duplicate(true)
	bad["facts"]["fact_coc_no_ticket"]["vi"] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	assert_null(GradeKeywords.load_from(path))
	assert_string_contains(GradeKeywords.last_error, "fact_coc_no_ticket")
	assert_push_error_count(1)


func test_missing_fallback_line_is_rejected() -> void:
	var path: String = "user://grade_keywords_no_feedback.json"
	var bad: Dictionary = _raw.duplicate(true)
	bad["fallback_feedback"] = " "
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	assert_null(GradeKeywords.load_from(path))
	assert_push_error_count(1)


static func _has_vi(entry: Variant) -> bool:
	return typeof(entry) == TYPE_DICTIONARY and typeof(entry.get("vi")) == TYPE_ARRAY \
		and not (entry["vi"] as Array).is_empty()
