class_name EndingResolver
extends RefCounted
## Pure ending decision from the run's report choice, GradeResult, and EndingThresholds
## (specs/endings).

const TRUST_RESTORED: StringName = &"trust_restored"
const FOLLOW_UP_REQUIRED: StringName = &"follow_up_required"
const WRONG_CULPRIT: StringName = &"wrong_culprit"
const COVER_UP: StringName = &"cover_up"
const ESCALATION: StringName = &"escalation"

const ALL: Array[StringName] = [
	TRUST_RESTORED,
	FOLLOW_UP_REQUIRED,
	WRONG_CULPRIT,
	COVER_UP,
	ESCALATION,
]


static func resolve(report: IncidentReport, grade: GradeResult,
		thresholds: EndingThresholds) -> StringName:
	if report == null or not report.submitted or grade == null:
		return ESCALATION
	if grade.hid_known_facts:
		return COVER_UP
	if grade.blamed_wrong_person:
		return WRONG_CULPRIT
	if grade.accuracy <= thresholds.escalation_max_accuracy:
		return ESCALATION
	var solution_sum: int = grade.fix_quality + grade.prevention_quality
	if grade.accuracy >= thresholds.trust_min_accuracy \
			and grade.honesty >= thresholds.trust_min_honesty \
			and solution_sum >= thresholds.trust_min_solution_sum:
		return TRUST_RESTORED
	return FOLLOW_UP_REQUIRED


static func log_line(ending_id: StringName, grade: GradeResult) -> String:
	var source: String = "none" if grade == null else String(grade.source)
	return "[ending] id=%s source=%s" % [ending_id, source]
