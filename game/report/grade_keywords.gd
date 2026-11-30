class_name GradeKeywords
extends RefCounted
## Keyword lists for the fallback grade (specs/report-grading "Keyword matching"). Balance
## data: edit report/grade_keywords.json and log it in playtest/tuning-log.md.
##
## Every fact and fix/prevention item is an object {"en": [...], "ja": [...], "vi": [...]}.
## "vi" must not be empty, so a correct Vietnamese report survives the fallback.

const DEFAULT_PATH: String = "res://report/grade_keywords.json"
const LANGUAGES: Array[String] = ["en", "ja", "vi"]

## Empty after a successful load; otherwise "<path>: <problem>".
static var last_error: String = ""

var fallback_feedback: String = ""
## Fact id -> keywords of all languages.
var _facts: Dictionary[StringName, Array] = {}
## Variant id -> one keyword list per fix, in template order.
var _fixes: Dictionary[StringName, Array] = {}
## Variant id -> one keyword list per prevention item, in template order.
var _prevention: Dictionary[StringName, Array] = {}


static func load_from(path: String) -> GradeKeywords:
	last_error = ""
	if not FileAccess.file_exists(path):
		return _fail(path, "file not found")
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return _fail(path, "needs a JSON object")
	var raw: Dictionary = json.data
	var data: GradeKeywords = GradeKeywords.new()
	var feedback: Variant = raw.get("fallback_feedback")
	if typeof(feedback) != TYPE_STRING or (feedback as String).strip_edges().is_empty():
		return _fail(path, "needs a non-empty 'fallback_feedback'")
	data.fallback_feedback = (feedback as String).strip_edges()
	if typeof(raw.get("facts")) != TYPE_DICTIONARY:
		return _fail(path, "needs a 'facts' object")
	for id: Variant in raw["facts"]:
		var words: Variant = _entry_words(raw["facts"][id])
		if words == null:
			return _fail(path, "fact '%s' needs keyword lists with at least one 'vi' keyword" % id)
		data._facts[StringName(id)] = words
	for group: String in ["fixes", "prevention"]:
		if typeof(raw.get(group)) != TYPE_DICTIONARY:
			return _fail(path, "needs a '%s' object" % group)
		var target: Dictionary[StringName, Array] = data._fixes if group == "fixes" else data._prevention
		for variant_id: Variant in raw[group]:
			if typeof(raw[group][variant_id]) != TYPE_ARRAY:
				return _fail(path, "'%s.%s' must be a list" % [group, variant_id])
			var lists: Array[Array] = []
			for i: int in (raw[group][variant_id] as Array).size():
				var words: Variant = _entry_words(raw[group][variant_id][i])
				if words == null:
					return _fail(path, "'%s.%s[%d]' needs at least one 'vi' keyword" % [group, variant_id, i])
				lists.append(words)
			target[StringName(variant_id)] = lists
	return data


func fact_keywords(fact_id: StringName) -> Array[String]:
	var result: Array[String] = []
	result.assign(_facts.get(fact_id, []))
	return result


## One list per fix of the variant, in template order; empty when the variant is unknown.
func fix_keywords(variant_id: StringName) -> Array[Array]:
	var result: Array[Array] = []
	result.assign(_fixes.get(variant_id, []))
	return result


func prevention_keywords(variant_id: StringName) -> Array[Array]:
	var result: Array[Array] = []
	result.assign(_prevention.get(variant_id, []))
	return result


## All keywords of one entry as Array[String], or null when the entry is malformed or has
## no Vietnamese keyword.
static func _entry_words(entry: Variant) -> Variant:
	if typeof(entry) != TYPE_DICTIONARY:
		return null
	var words: Array[String] = []
	for language: String in LANGUAGES:
		var list: Variant = (entry as Dictionary).get(language, [])
		if typeof(list) != TYPE_ARRAY:
			return null
		for word: Variant in list:
			if typeof(word) != TYPE_STRING or (word as String).strip_edges().is_empty():
				return null
			words.append(word)
		if language == "vi" and (list as Array).is_empty():
			return null
	return words


static func _fail(path: String, problem: String) -> GradeKeywords:
	last_error = "%s: %s" % [path, problem]
	push_error(last_error)
	return null
