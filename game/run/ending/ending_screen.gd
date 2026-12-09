class_name EndingScreen
extends Control
## Ending and hidden-truth reveal screen (specs/endings), laid out for the 640x360 viewport.

signal new_case_pressed

@onready var _title_label: Label = %TitleLabel
@onready var _summary_label: Label = %SummaryLabel
@onready var _scores_label: Label = %ScoresLabel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _blame_note_label: Label = %BlameNoteLabel
@onready var _missed_label: Label = %MissedLabel
@onready var _truth_label: Label = %TruthLabel
@onready var _new_case_button: Button = %NewCaseButton


func _ready() -> void:
	_new_case_button.pressed.connect(func() -> void: new_case_pressed.emit())


func populate(ending_id: StringName, copy: EndingCopy, sheet: TruthSheet,
		template: CaseTemplate, revealed_ids: Array[StringName],
		report: IncidentReport, grade: GradeResult) -> void:
	var entry: Dictionary = copy.entry_for(ending_id) if copy != null else {}
	_title_label.text = entry.get("title", String(ending_id))
	_summary_label.text = entry.get("summary", "")

	if report == null or not report.submitted or grade == null:
		_scores_label.text = "Scores: No report was submitted."
		_feedback_label.text = "Feedback: You went into the 5 PM meeting without a report."
		_blame_note_label.visible = false
	else:
		_scores_label.text = "Scores — Accuracy: %d/3  |  Honesty: %d/3  |  Fix: %d/3  |  Prevention: %d/3" % [
			grade.accuracy, grade.honesty, grade.fix_quality, grade.prevention_quality,
		]
		var prefix: String = "Feedback (Graded offline): " if grade.source == GradeResult.SOURCE_KEYWORDS else "Feedback: "
		_feedback_label.text = prefix + grade.feedback
		var variant: CaseTemplate.Variant = template.find_variant(sheet.root_cause_id) \
			if template != null and sheet != null else null
		if grade.blamed_wrong_person and variant != null:
			_blame_note_label.visible = true
			_blame_note_label.text = _format_blame_note(
				variant, template, ending_id == EndingResolver.COVER_UP)
		else:
			_blame_note_label.visible = false

	_missed_label.text = _format_missed(sheet, revealed_ids)
	_truth_label.text = _format_truth(sheet, template)


func _format_blame_note(variant: CaseTemplate.Variant, template: CaseTemplate,
		is_cover_up: bool) -> String:
	var lead: String = "Wrong blame: You also wrongly blamed someone who was not at fault." \
		if is_cover_up else "Wrong blame: Your report wrongly blamed someone who was not at fault."
	var lines: Array[String] = [lead]
	var not_to_blame: String = _npc_names(variant.not_to_blame, template)
	if not not_to_blame.is_empty():
		lines.append("Not to blame: %s" % not_to_blame)
	var not_sole: String = _npc_names(variant.not_sole_blame, template)
	if not not_sole.is_empty():
		lines.append("Not solely to blame: %s" % not_sole)
	return "\n".join(lines)


func _format_missed(sheet: TruthSheet, revealed_ids: Array[StringName]) -> String:
	if sheet == null:
		return "What you missed: —"
	var missed: Array[String] = []
	for fact: CaseTemplate.Fact in sheet.chain:
		if not revealed_ids.has(fact.id):
			missed.append("- %s" % fact.text)
	if missed.is_empty():
		return "What you missed: You found every key fact."
	return "What you missed:\n" + "\n".join(missed)


func _format_truth(sheet: TruthSheet, template: CaseTemplate) -> String:
	if sheet == null:
		return "Hidden truth: —"
	var variant: CaseTemplate.Variant = template.find_variant(sheet.root_cause_id) \
		if template != null else null
	var lines: Array[String] = [
		"Hidden truth:",
		sheet.root_cause_description,
		"Key facts:",
	]
	for fact: CaseTemplate.Fact in sheet.chain:
		var holder: String = _holder_name(sheet.knowledge.get(fact.id, ""), template)
		lines.append("- %s [%s]" % [fact.text, holder])
	if variant != null and not variant.responsible.is_empty():
		lines.append("Process gaps:")
		for gap: String in variant.responsible:
			lines.append("- %s" % gap)
	if not sheet.fixes.is_empty():
		lines.append("Immediate fixes:")
		for fix: String in sheet.fixes:
			lines.append("- %s" % fix)
	if not sheet.prevention.is_empty():
		lines.append("Prevention:")
		for item: String in sheet.prevention:
			lines.append("- %s" % item)
	return "\n".join(lines)


func _npc_names(ids: Array[StringName], template: CaseTemplate) -> String:
	var names: Array[String] = []
	for npc_id: StringName in ids:
		names.append(_npc_display_name(npc_id, template))
	return ", ".join(names)


func _npc_display_name(npc_id: StringName, template: CaseTemplate) -> String:
	if template != null:
		for npc: CaseTemplate.Npc in template.npcs:
			if npc.id == npc_id:
				return npc.display_name
	return String(npc_id)


func _holder_name(holder: String, template: CaseTemplate) -> String:
	if holder.begins_with("npc:"):
		return _npc_display_name(StringName(holder.trim_prefix("npc:")), template)
	if holder.begins_with("artifact:"):
		return ArtifactDocument.display_name(StringName(holder.trim_prefix("artifact:")))
	return holder
