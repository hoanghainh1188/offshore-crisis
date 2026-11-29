extends GutTest
## Game-side reply check (specs/npc-ai-reply: exact expected reveal, types, length).

const HELD: Array[StringName] = [&"fact_a"]
const NONE: Array[StringName] = []


func _reply(line: Variant, ids: Variant) -> Dictionary:
	return {"line": line, "revealed_fact_ids": ids}


func test_exact_match_is_accepted() -> void:
	assert_true(NpcReplyCheck.accepts(_reply("Fine.", ["fact_a"]), HELD))
	assert_true(NpcReplyCheck.accepts(_reply("No idea.", []), NONE))


func test_extra_id_is_rejected() -> void:
	assert_false(NpcReplyCheck.accepts(_reply("Fine.", ["fact_a", "fact_root"]), HELD))
	assert_false(NpcReplyCheck.accepts(_reply("Fine.", ["fact_coc_no_ticket"]), NONE))


func test_missing_id_is_rejected() -> void:
	assert_false(NpcReplyCheck.accepts(_reply("Fine.", []), HELD))


func test_duplicate_id_is_rejected() -> void:
	assert_false(NpcReplyCheck.accepts(_reply("Fine.", ["fact_a", "fact_a"]), HELD))


func test_non_string_id_is_rejected() -> void:
	assert_false(NpcReplyCheck.accepts(_reply("Fine.", [42]), HELD))
	assert_false(NpcReplyCheck.accepts(_reply("Fine.", "fact_a"), HELD))


func test_non_string_line_is_rejected() -> void:
	assert_false(NpcReplyCheck.accepts(_reply(42, ["fact_a"]), HELD))
	assert_false(NpcReplyCheck.accepts({"revealed_fact_ids": ["fact_a"]}, HELD))


func test_line_length_bounds() -> void:
	assert_false(NpcReplyCheck.accepts(_reply("", []), NONE))
	assert_false(NpcReplyCheck.accepts(_reply("  \n ", []), NONE), "blank line")
	assert_true(NpcReplyCheck.accepts(_reply("a".repeat(300), []), NONE))
	assert_false(NpcReplyCheck.accepts(_reply("a".repeat(301), []), NONE))
