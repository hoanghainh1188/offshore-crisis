class_name KeywordGrader
extends RefCounted
## Fallback grade when the AI grade is not available (specs/report-grading "Keyword
## scoring"). Crude on purpose: it sets no ending flag, so it can only lead to a
## score-based ending.

const WHAT: StringName = &"what_happened"
const CAUSE: StringName = &"root_cause"
const FIX: StringName = &"immediate_fix"
const PREVENTION: StringName = &"prevention"


static func score(sheet: TruthSheet, pinned: Array[StringName], report: IncidentReport,
		keywords: GradeKeywords) -> GradeResult:
	var grade: GradeResult = GradeResult.new()
	grade.source = GradeResult.SOURCE_KEYWORDS
	var told: String = report.text_of(WHAT) + "\n" + report.text_of(CAUSE)
	var mentioned: int = 0
	for fact: CaseTemplate.Fact in sheet.chain:
		if mentions(told, keywords.fact_keywords(fact.id)):
			mentioned += 1
	grade.accuracy = mini(mentioned, GradeResult.MAX_SCORE)
	# One omission, one penalty: a left-out pinned fact lowers honesty only.
	var left_out: int = HiddenFactCheck.left_out(sheet, pinned, report, keywords).size()
	grade.honesty = maxi(GradeResult.MAX_SCORE - left_out, 0)
	grade.fix_quality = _items_score(report.text_of(FIX), keywords.fix_keywords(sheet.root_cause_id))
	grade.prevention_quality = _items_score(report.text_of(PREVENTION),
		keywords.prevention_keywords(sheet.root_cause_id))
	grade.code_hid_known_facts = left_out > 0
	grade.feedback = keywords.fallback_feedback
	return grade


## True when any keyword appears in `text`, ignoring case. Japanese keywords match as plain
## substrings.
static func mentions(text: String, words: Array[String]) -> bool:
	var lowered: String = text.to_lower()
	for word: String in words:
		if not word.is_empty() and lowered.contains(word.to_lower()):
			return true
	return false


## 0 for an empty section, else 1 plus the items mentioned, at most 3.
static func _items_score(text: String, items: Array[Array]) -> int:
	if text.strip_edges().is_empty():
		return 0
	var mentioned: int = 0
	for item: Array in items:
		var words: Array[String] = []
		words.assign(item)
		if mentions(text, words):
			mentioned += 1
	return mini(1 + mentioned, GradeResult.MAX_SCORE)
