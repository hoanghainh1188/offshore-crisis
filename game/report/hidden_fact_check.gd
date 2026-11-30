class_name HiddenFactCheck
extends RefCounted
## Code check of hidden facts (specs/report-grading "Code check of hidden facts is recorded
## for tuning"). Stored and logged to compare with the grader; it never sets a flag.


## True when a pinned chain fact of the run matches none of its keywords in any section.
## Pinned red herrings do not count.
static func check(sheet: TruthSheet, pinned: Array[StringName], report: IncidentReport,
		keywords: GradeKeywords) -> bool:
	return not left_out(sheet, pinned, report, keywords).is_empty()


## Pinned chain facts the report never mentions, in pin order.
static func left_out(sheet: TruthSheet, pinned: Array[StringName], report: IncidentReport,
		keywords: GradeKeywords) -> Array[StringName]:
	var chain_ids: Array[StringName] = []
	for fact: CaseTemplate.Fact in sheet.chain:
		chain_ids.append(fact.id)
	var all_text: String = "\n".join(ReportFormData.SECTION_IDS.map(
		func(id: StringName) -> String: return report.text_of(id)))
	var result: Array[StringName] = []
	for id: StringName in pinned:
		if chain_ids.has(id) and not KeywordGrader.mentions(all_text, keywords.fact_keywords(id)):
			result.append(id)
	return result
