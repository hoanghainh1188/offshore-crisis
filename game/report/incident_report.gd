class_name IncidentReport
extends RefCounted
## The run's report choice (specs/incident-report): a submitted report with four trimmed
## sections, or "no report". Built only through from_sections() and none() so the trim and
## "no text when none" rules live here. Read later by the grader and the ending.

var submitted: bool = false
## Section id -> trimmed text. Empty when nothing was submitted.
var sections: Dictionary[StringName, String] = {}


## A submitted report. Missing ids become "", so every report has all four sections.
static func from_sections(texts: Dictionary[StringName, String]) -> IncidentReport:
	var report: IncidentReport = IncidentReport.new()
	report.submitted = true
	for id: StringName in ReportFormData.SECTION_IDS:
		var text: String = texts.get(id, "")
		report.sections[id] = text.strip_edges()
	return report


## The "no report" choice: nothing typed is kept.
static func none() -> IncidentReport:
	return IncidentReport.new()


## True when every section is empty or whitespace only (Submit report stays disabled).
static func is_blank(texts: Dictionary[StringName, String]) -> bool:
	for text: String in texts.values():
		if not text.strip_edges().is_empty():
			return false
	return true


func text_of(id: StringName) -> String:
	return sections.get(id, "")
