class_name ReportLog
extends RefCounted
## Log line for the report choice (specs/incident-report). Never the report text: it is the
## player's writing, and the grader gets it through GameState, not the console.


static func format(report: IncidentReport) -> String:
	return "[report] submitted" if report.submitted else "[report] none"
