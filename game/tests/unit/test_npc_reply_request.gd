extends GutTest
## Ids-only request body for POST /npc-reply (specs/npc-ai-reply).

const FIELDS: Array[String] = ["attitude", "fact_id", "history", "npc_id", "question_id", "template_id"]

var _template: CaseTemplate
var _data: DialogueData


func before_all() -> void:
	_template = CaseTemplateLoader.new().load_template("res://case/templates/wrong_delivery.json")
	_data = DialogueData.load_from("res://dialogue/dialogue_offline.json", _template)


func _sheet_where(fact_id: StringName, holder: String) -> TruthSheet:
	for seed_value: int in range(1, 500):
		var sheet: TruthSheet = CaseGenerator.new().generate(_template, seed_value)
		if sheet.knowledge.get(fact_id, "") == holder:
			return sheet
	fail_test("no seed gives %s to %s" % [fact_id, holder])
	return null


func _question(npc: StringName, id: StringName) -> DialogueData.Question:
	for question: DialogueData.Question in _data.questions_for(npc):
		if question.id == id:
			return question
	return null


func _build(sheet: TruthSheet, npc: StringName, question: DialogueData.Question,
		earlier: Array[DialogueData.Question] = []) -> Dictionary:
	return NpcReplyRequest.build(_template.id, sheet, npc, question, earlier)


func test_held_fact_is_sent() -> void:
	var sheet: TruthSheet = _sheet_where(&"fact_lit_ticket_calendar", "npc:linh")
	var body: Dictionary = _build(sheet, &"linh", _question(&"linh", &"linh_ticket_wording"))
	assert_eq(body["fact_id"], "fact_lit_ticket_calendar")
	assert_eq(body["attitude"], String(sheet.attitudes[&"linh"]))
	assert_eq(body["template_id"], "wrong_delivery")


func test_fact_held_elsewhere_is_null() -> void:
	var sheet: TruthSheet = _sheet_where(&"fact_lit_ticket_calendar", "artifact:ticket")
	var body: Dictionary = _build(sheet, &"linh", _question(&"linh", &"linh_ticket_wording"))
	assert_eq(body["fact_id"], null)


func test_body_has_exactly_the_contract_fields() -> void:
	var sheet: TruthSheet = CaseGenerator.new().generate(_template, 7)
	var body: Dictionary = _build(sheet, &"linh", _question(&"linh", &"linh_release_work"))
	var keys: Array = body.keys()
	keys.sort()
	assert_eq(keys, FIELDS)


func test_history_is_last_three_oldest_first() -> void:
	var sheet: TruthSheet = CaseGenerator.new().generate(_template, 7)
	var linh: Array[DialogueData.Question] = _data.questions_for(&"linh")
	var earlier: Array[DialogueData.Question] = [linh[0], linh[1], linh[2], linh[3]]
	var body: Dictionary = _build(sheet, &"linh", linh[4], earlier)
	var ids: Array = (body["history"] as Array).map(func(entry: Dictionary) -> String: return entry["question_id"])
	assert_eq(ids, [String(linh[1].id), String(linh[2].id), String(linh[3].id)])
	for entry: Dictionary in body["history"]:
		assert_eq(entry.keys().size(), 2)


func test_history_uses_the_holds_rule() -> void:
	var sheet: TruthSheet = _sheet_where(&"fact_lit_ticket_calendar", "npc:linh")
	var held: DialogueData.Question = _question(&"linh", &"linh_ticket_wording")
	var body: Dictionary = _build(sheet, &"linh", _question(&"linh", &"linh_release_work"), [held])
	assert_eq(body["history"], [{"question_id": "linh_ticket_wording", "fact_id": "fact_lit_ticket_calendar"}])


func test_first_question_has_empty_history() -> void:
	var sheet: TruthSheet = CaseGenerator.new().generate(_template, 7)
	assert_eq(_build(sheet, &"minh", _data.questions_for(&"minh")[0])["history"], [])


## Sweep: the body never carries text, variant ids or foreign fact ids.
func test_no_hidden_truth_in_any_request() -> void:
	var variant_ids: Array[String] = []
	for variant: CaseTemplate.Variant in _template.variants:
		variant_ids.append(String(variant.id))
	for seed_value: int in range(1, 21):
		var sheet: TruthSheet = CaseGenerator.new().generate(_template, seed_value)
		for npc: CaseTemplate.Npc in _template.npcs:
			if not _data.has_npc(npc.id):
				continue
			var questions: Array[DialogueData.Question] = _data.questions_for(npc.id)
			for i: int in questions.size():
				var earlier: Array[DialogueData.Question] = questions.slice(0, i)
				var body: Dictionary = _build(sheet, npc.id, questions[i], earlier)
				var allowed: Array = [body["fact_id"]]
				for entry: Dictionary in body["history"]:
					allowed.append(entry["fact_id"])
				var dump: String = JSON.stringify(body)
				assert_false(dump.contains(questions[i].text), "no question text")
				for variant_id: String in variant_ids:
					assert_false(dump.contains("\"%s\"" % variant_id), "no variant id")
				for fact_id: StringName in sheet.knowledge.keys():
					if not allowed.has(String(fact_id)):
						assert_false(dump.contains(String(fact_id)), "no foreign fact id %s" % fact_id)
