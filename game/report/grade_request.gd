class_name GradeRequest
extends RefCounted
## Builds the body of POST /grade-report (specs/report-grading "Grade request content").
## Ids and the four report sections only: the backend looks up every fact text itself.


## `revealed` is in reveal order; the board gives pins in pin order.
static func build(sheet: TruthSheet, revealed: Array[StringName], board: ClueBoardState,
		report: IncidentReport) -> Dictionary:
	var sections: Dictionary = {}
	for id: StringName in ReportFormData.SECTION_IDS:
		sections[String(id)] = report.text_of(id).strip_edges()
	return {
		"template_id": String(sheet.template_id),
		"variant_id": String(sheet.root_cause_id),
		"red_herring_ids": _strings(sheet.red_herrings.map(func(fact: CaseTemplate.Fact) -> StringName: return fact.id)),
		"revealed_fact_ids": _strings(revealed),
		"pinned_fact_ids": _strings(board.pinned_ids()),
		"report": sections,
	}


static func _strings(ids: Array) -> Array[String]:
	var result: Array[String] = []
	for id: Variant in ids:
		result.append(String(id))
	return result
