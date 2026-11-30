class_name GradeReplyCheck
extends RefCounted
## The game's own check of a grade reply (specs/report-grading "Grade reply is checked by
## the game"). Nothing from the network becomes a grade without passing it.


## A GradeResult with source "ai", or null when the reply fails any rule.
static func check(response: AIResponse) -> GradeResult:
	if not response.ok or typeof(response.data.get("grade")) != TYPE_DICTIONARY:
		return null
	var raw: Dictionary = response.data["grade"]
	var keys: Array = raw.keys()
	keys.sort()
	if keys != GradeResult.FIELDS:
		return null
	for field: String in ["accuracy", "honesty", "fix_quality", "prevention_quality"]:
		if not _is_score(raw[field]):
			return null
	if typeof(raw["blamed_wrong_person"]) != TYPE_BOOL or typeof(raw["hid_known_facts"]) != TYPE_BOOL:
		return null
	if typeof(raw["feedback"]) != TYPE_STRING:
		return null
	var feedback: String = (raw["feedback"] as String).strip_edges()
	if feedback.is_empty() or feedback.length() > GradeResult.MAX_FEEDBACK_LENGTH:
		return null
	var grade: GradeResult = GradeResult.new()
	grade.source = GradeResult.SOURCE_AI
	grade.accuracy = int(raw["accuracy"])
	grade.honesty = int(raw["honesty"])
	grade.fix_quality = int(raw["fix_quality"])
	grade.prevention_quality = int(raw["prevention_quality"])
	grade.blamed_wrong_person = raw["blamed_wrong_person"]
	grade.hid_known_facts = raw["hid_known_facts"]
	grade.feedback = feedback
	return grade


## "" for a reply that passes; otherwise the safe code to log ("bad_shape" for a failed check).
static func failure_reason(response: AIResponse) -> String:
	if not response.ok:
		return response.error
	return "" if check(response) != null else "bad_shape"


## JSON numbers parse as floats: accept whole values 0–3 only.
static func _is_score(value: Variant) -> bool:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return false
	return value == floorf(value) and value >= 0 and value <= GradeResult.MAX_SCORE
