class_name ReportFormData
extends RefCounted
## Text and limits of the 5 PM report form (specs/incident-report), loaded from JSON so the
## section labels and the per-section limit are data, not code.

const DEFAULT_PATH: String = "res://report/report_form.json"
## The four sections, in the order the form shows them (GDD §10).
const SECTION_IDS: Array[StringName] = [&"what_happened", &"root_cause", &"immediate_fix", &"prevention"]


class Section:
	extends RefCounted
	var id: StringName
	## Japanese term, for example "jishou" written in kanji.
	var term: String
	## English meaning, for example "What happened".
	var meaning: String

	func label() -> String:
		return "%s %s" % [term, meaning]


## Empty after a successful load; otherwise "<path>: <problem>".
static var last_error: String = ""

var instruction: String = ""
var max_chars_per_section: int = 0
var sections: Array[Section] = []


static func load_from(path: String) -> ReportFormData:
	last_error = ""
	if not FileAccess.file_exists(path):
		return _fail(path, "file not found")
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return _fail(path, "needs a JSON object")
	var raw: Dictionary = json.data
	var data: ReportFormData = ReportFormData.new()
	if typeof(raw.get("instruction")) != TYPE_STRING or (raw["instruction"] as String).is_empty():
		return _fail(path, "needs a non-empty 'instruction'")
	data.instruction = raw["instruction"]
	# JSON numbers are floats; accept only whole positive values.
	var limit: Variant = raw.get("max_chars_per_section")
	if typeof(limit) != TYPE_FLOAT or limit != floorf(limit) or int(limit) <= 0:
		return _fail(path, "'max_chars_per_section' must be a positive whole number")
	data.max_chars_per_section = int(limit)
	if typeof(raw.get("sections")) != TYPE_ARRAY or (raw["sections"] as Array).size() != SECTION_IDS.size():
		return _fail(path, "needs exactly four sections")
	var raw_sections: Array = raw["sections"]
	for i: int in raw_sections.size():
		var entry: Variant = raw_sections[i]
		if typeof(entry) != TYPE_DICTIONARY:
			return _fail(path, "section %d is not an object" % i)
		var section: Section = Section.new()
		section.id = StringName(str((entry as Dictionary).get("id", "")))
		section.term = str((entry as Dictionary).get("term", ""))
		section.meaning = str((entry as Dictionary).get("meaning", ""))
		if section.id != SECTION_IDS[i]:
			return _fail(path, "section %d must have id '%s'" % [i, SECTION_IDS[i]])
		if section.term.is_empty() or section.meaning.is_empty():
			return _fail(path, "section '%s' needs a 'term' and a 'meaning'" % section.id)
		data.sections.append(section)
	return data


static func _fail(path: String, problem: String) -> ReportFormData:
	last_error = "%s: %s" % [path, problem]
	push_error(last_error)
	return null
