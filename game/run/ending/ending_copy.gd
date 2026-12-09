class_name EndingCopy
extends RefCounted
## Loads ending titles and summaries from a JSON data file (specs/endings).

static var last_error: String = ""

var _entries: Dictionary[StringName, Dictionary] = {}


static func load_from(path: String) -> EndingCopy:
	last_error = ""
	if not FileAccess.file_exists(path):
		return _fail(path, "file not found")
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return _fail(path, "invalid JSON at line %d: %s" % [json.get_error_line(), json.get_error_message()])
	if typeof(json.data) != TYPE_DICTIONARY:
		return _fail(path, "top level must be an object")
	var raw: Dictionary = json.data as Dictionary
	var copy: EndingCopy = EndingCopy.new()
	for ending_id: StringName in EndingResolver.ALL:
		var key: String = String(ending_id)
		if typeof(raw.get(key)) != TYPE_DICTIONARY:
			return _fail(path, "missing entry '%s'" % key)
		var entry: Dictionary = raw[key]
		for field: String in ["title", "summary"]:
			var val: Variant = entry.get(field)
			if typeof(val) != TYPE_STRING or (val as String).strip_edges().is_empty():
				return _fail(path, "entry '%s' is missing non-empty '%s'" % [key, field])
		copy._entries[ending_id] = {"title": entry["title"], "summary": entry["summary"]}
	return copy


static func _fail(path: String, problem: String) -> EndingCopy:
	last_error = "%s: %s" % [path, problem]
	push_error(last_error)
	return null


func entry_for(ending_id: StringName) -> Dictionary:
	return _entries.get(ending_id, {})
