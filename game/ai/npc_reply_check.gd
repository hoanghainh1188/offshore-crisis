class_name NpcReplyCheck
extends RefCounted
## Game-side check of an AI reply (specs/npc-ai-reply). Mirrors the server check: the
## game trusts the line only when its tags equal the reveal it decided itself.

const MAX_LINE_LENGTH: int = 300


## True when `reply` has a non-blank string line of at most 300 characters and its revealed_fact_ids are
## unique strings equal to `expected` as a set.
static func accepts(reply: Dictionary, expected: Array[StringName]) -> bool:
	var line: Variant = reply.get("line")
	if typeof(line) != TYPE_STRING or (line as String).strip_edges().is_empty() \
			or (line as String).length() > MAX_LINE_LENGTH:
		return false
	var ids: Variant = reply.get("revealed_fact_ids")
	if typeof(ids) != TYPE_ARRAY or (ids as Array).size() != expected.size():
		return false
	var seen: Dictionary[StringName, bool] = {}
	for id: Variant in ids:
		if typeof(id) != TYPE_STRING or seen.has(StringName(id)) or not expected.has(StringName(id)):
			return false
		seen[StringName(id)] = true
	return true
