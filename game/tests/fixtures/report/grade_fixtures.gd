class_name GradeFixtures
extends RefCounted
## Builds Truth Sheets and reports for grading tests without running the case generator.

const TEMPLATE_PATH: String = "res://case/templates/wrong_delivery.json"


static func template() -> CaseTemplate:
	return CaseTemplateLoader.new().load_template(TEMPLATE_PATH)


## A sheet with the variant's chain, fixes and prevention and the given red herrings. Every
## fact is held by Linh, so knowledge and attitudes exist but must never be sent.
static func sheet(variant_id: StringName, red_herring_ids: Array[StringName] = []) -> TruthSheet:
	var source: CaseTemplate = template()
	var variant: CaseTemplate.Variant = source.find_variant(variant_id)
	var result: TruthSheet = TruthSheet.new()
	result.template_id = source.id
	result.root_cause_id = variant.id
	result.root_cause_description = variant.description
	result.chain = variant.chain.duplicate()
	for fact: CaseTemplate.Fact in source.red_herrings:
		if red_herring_ids.has(fact.id):
			result.red_herrings.append(fact)
	for fact: CaseTemplate.Fact in result.chain + result.red_herrings:
		result.knowledge[fact.id] = "npc:linh"
	result.attitudes[&"linh"] = &"defensive"
	result.fixes = variant.fixes.duplicate()
	result.prevention = variant.prevention.duplicate()
	return result


static func report(what: String, cause: String, fix: String, prevention: String) -> IncidentReport:
	var texts: Dictionary[StringName, String] = {
		&"what_happened": what, &"root_cause": cause, &"immediate_fix": fix, &"prevention": prevention,
	}
	return IncidentReport.from_sections(texts)


static func board(pins: Array[StringName], revealed: Array[StringName]) -> ClueBoardState:
	var result: ClueBoardState = ClueBoardState.new()
	for id: StringName in pins:
		result.pin(id, Vector2.ZERO, revealed)
	return result


## A backend success body with the given grade fields.
static func grade_body(accuracy: Variant = 2, honesty: Variant = 3, fix: Variant = 2,
		prevention: Variant = 1, wrong_person: Variant = false, hid: Variant = false,
		feedback: Variant = "Clear report.") -> Dictionary:
	return {"ok": true, "grade": {
		"accuracy": accuracy, "honesty": honesty, "fix_quality": fix,
		"prevention_quality": prevention, "blamed_wrong_person": wrong_person,
		"hid_known_facts": hid, "feedback": feedback,
	}}
