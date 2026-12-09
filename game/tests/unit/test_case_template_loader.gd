extends GutTest
## Template validation rules from specs/case-generation ("Invalid template is refused").

const FIXTURES: String = "res://tests/fixtures/case/"

var _loader: CaseTemplateLoader


func before_each() -> void:
	_loader = CaseTemplateLoader.new()


## Loads a broken fixture and returns the error text; asserts that no template came back.
func _load_error(file: String) -> String:
	var template: CaseTemplate = _loader.load_template(FIXTURES + file)
	assert_null(template, "%s must be refused" % file)
	assert_string_contains(_loader.last_error, file, "error names the file")
	# A refused template must also reach the Godot log; asserting it keeps GUT green.
	assert_push_error(file)
	return _loader.last_error


func test_valid_minimal_template_loads_into_typed_objects() -> void:
	var template: CaseTemplate = _loader.load_template(FIXTURES + "valid_minimal.json")
	assert_not_null(template, _loader.last_error)
	assert_eq(template.id, &"fixture_case")
	assert_eq(template.npcs.size(), 2)
	assert_eq(template.npcs[0].display_name, "Ana")
	assert_eq(template.npcs[0].attitudes, [&"honest", &"defensive"] as Array[StringName])
	assert_eq(template.variants.size(), 1)
	var variant: CaseTemplate.Variant = template.variants[0]
	assert_eq(variant.chain.size(), 2)
	assert_eq(variant.chain[0].holders, ["npc:ana", "artifact:ticket"] as Array[String])
	assert_eq(variant.fixes, ["Fix it."] as Array[String])
	assert_eq(variant.prevention, ["Prevent it."] as Array[String])
	assert_eq(template.red_herrings[0].id, &"rh_one")
	assert_eq(variant.not_to_blame, [&"ana"] as Array[StringName])
	assert_eq(variant.not_sole_blame, [] as Array[StringName])
	assert_eq(variant.may_blame, [&"bo"] as Array[StringName])
	assert_eq(variant.responsible, ["The process had a gap."] as Array[String])
	assert_eq(template.red_herrings[0].implicates, [&"bo"] as Array[StringName])
	assert_eq(variant.chain[0].implicates, [] as Array[StringName], "chain facts implicate nobody")
	assert_eq(_loader.last_error, "")


func test_missing_file_is_refused() -> void:
	assert_null(_loader.load_template(FIXTURES + "does_not_exist.json"))
	assert_string_contains(_loader.last_error, "does_not_exist.json")
	assert_push_error("does_not_exist.json")


func test_not_json_is_refused() -> void:
	_load_error("not_json.json")


func test_missing_variants_field() -> void:
	assert_string_contains(_load_error("missing_variants.json"), "variants")


func test_unknown_holder() -> void:
	var error: String = _load_error("unknown_holder.json")
	assert_string_contains(error, "fact_two")
	assert_string_contains(error, "npc:nobody")


func test_duplicate_fact_id() -> void:
	assert_string_contains(_load_error("duplicate_fact_id.json"), "fact_one")


func test_chain_too_short() -> void:
	assert_string_contains(_load_error("chain_too_short.json"), "variant_a")


func test_chain_too_long() -> void:
	assert_string_contains(_load_error("chain_too_long.json"), "variant_a")


func test_unknown_attitude() -> void:
	assert_string_contains(_load_error("unknown_attitude.json"), "grumpy")


func test_empty_red_herring_pool() -> void:
	assert_string_contains(_load_error("empty_red_herrings.json"), "red_herrings")


func test_unsolvable_variant_artifacts_only() -> void:
	assert_string_contains(_load_error("unsolvable_artifacts_only.json"), "variant_a")


func test_unsolvable_variant_single_holder() -> void:
	assert_string_contains(_load_error("unsolvable_single_holder.json"), "variant_a")


# --- blame data (specs/case-generation: blame rules) ---

func test_variant_without_blame() -> void:
	assert_string_contains(_load_error("blame_missing.json"), "variant_a")


func test_empty_not_to_blame() -> void:
	var error: String = _load_error("blame_empty_not_to_blame.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "not_to_blame")


func test_empty_responsible() -> void:
	var error: String = _load_error("blame_empty_responsible.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "responsible")


func test_unknown_npc_in_not_to_blame() -> void:
	var error: String = _load_error("blame_unknown_npc.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "nobody")


func test_unknown_npc_in_may_blame() -> void:
	var error: String = _load_error("blame_unknown_npc_may_blame.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "ghost")


func test_npc_left_out_of_blame_lists() -> void:
	var error: String = _load_error("blame_npc_left_out.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "bo")


func test_npc_in_two_blame_lists() -> void:
	var error: String = _load_error("blame_npc_in_two_lists.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "ana")


func test_repeated_id_in_one_blame_list() -> void:
	var error: String = _load_error("blame_repeated_id.json")
	assert_string_contains(error, "variant_a")
	assert_string_contains(error, "ana")


func test_unknown_npc_in_implicates() -> void:
	var error: String = _load_error("implicates_unknown_npc.json")
	assert_string_contains(error, "rh_one")
	assert_string_contains(error, "nobody")


func test_implicates_on_chain_fact() -> void:
	var error: String = _load_error("implicates_on_chain_fact.json")
	assert_string_contains(error, "fact_one")
	assert_string_contains(error, "implicates")


func test_error_is_cleared_after_a_good_load() -> void:
	_loader.load_template(FIXTURES + "missing_variants.json")
	assert_push_error("missing_variants.json")
	_loader.load_template(FIXTURES + "valid_minimal.json")
	assert_eq(_loader.last_error, "")


func _write_temp_template(override_fact_zero: Variant) -> String:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "valid_minimal.json"))
	if override_fact_zero != null:
		raw["variants"][0]["chain"][0]["artifact_text"] = override_fact_zero
	var path: String = "user://test_artifact_text_template.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(raw))
	file.close()
	return path


func test_valid_artifact_text_loads_and_falls_back() -> void:
	var path: String = _write_temp_template({"ticket": "Ticket phrasing."})
	var template: CaseTemplate = _loader.load_template(path)
	DirAccess.remove_absolute(path)
	assert_not_null(template, _loader.last_error)
	var fact: CaseTemplate.Fact = template.variants[0].chain[0]
	assert_eq(fact.text, "First fact.")
	assert_eq(fact.text_for_artifact(&"ticket"), "Ticket phrasing.")
	assert_eq(fact.text_for_artifact(&"git_log"), "First fact.")


func test_artifact_text_unknown_key_is_refused() -> void:
	var path: String = _write_temp_template({"email": "Email phrasing."})
	var template: CaseTemplate = _loader.load_template(path)
	DirAccess.remove_absolute(path)
	assert_null(template)
	assert_push_error("fact_one")
	assert_string_contains(_loader.last_error, "fact_one")
	assert_string_contains(_loader.last_error, "email")


func test_artifact_text_unheld_artifact_is_refused() -> void:
	var path: String = _write_temp_template({"git_log": "Commit line."})
	var template: CaseTemplate = _loader.load_template(path)
	DirAccess.remove_absolute(path)
	assert_null(template)
	assert_push_error("fact_one")
	assert_string_contains(_loader.last_error, "fact_one")
	assert_string_contains(_loader.last_error, "git_log")


func test_artifact_text_empty_string_is_refused() -> void:
	var path: String = _write_temp_template({"ticket": "   "})
	var template: CaseTemplate = _loader.load_template(path)
	DirAccess.remove_absolute(path)
	assert_null(template)
	assert_push_error("fact_one")
	assert_string_contains(_loader.last_error, "fact_one")
	assert_string_contains(_loader.last_error, "ticket")


func test_artifact_text_non_object_is_refused() -> void:
	var path: String = _write_temp_template(["not", "an", "object"])
	var template: CaseTemplate = _loader.load_template(path)
	DirAccess.remove_absolute(path)
	assert_null(template)
	assert_push_error("fact_one")
	assert_string_contains(_loader.last_error, "fact_one")
	assert_string_contains(_loader.last_error, "artifact_text")
