extends GutTest
## The shipped "Wrong Delivery" template (specs/case-generation, template content).

const PATH: String = "res://case/templates/wrong_delivery.json"

var _template: CaseTemplate


func before_all() -> void:
	_template = CaseTemplateLoader.new().load_template(PATH)


func test_shipped_template_loads() -> void:
	assert_not_null(_template)
	assert_eq(_template.id, &"wrong_delivery")


func test_has_the_three_variants() -> void:
	var ids: Array[StringName] = []
	for variant: CaseTemplate.Variant in _template.variants:
		ids.append(variant.id)
	assert_eq(ids, [&"lost_in_translation", &"chat_only_change", &"polite_yes"] as Array[StringName])


func test_has_the_five_npcs_with_attitudes() -> void:
	var ids: Array[StringName] = []
	for npc: CaseTemplate.Npc in _template.npcs:
		ids.append(npc.id)
		assert_false(npc.attitudes.is_empty(), "%s has an attitude pool" % npc.id)
	assert_eq(ids, [&"linh", &"minh", &"trang", &"hana", &"tanaka"] as Array[StringName])


func test_has_at_least_three_red_herrings() -> void:
	assert_gte(_template.red_herrings.size(), 3)


func test_variant_shape() -> void:
	for variant: CaseTemplate.Variant in _template.variants:
		assert_false(variant.description.is_empty(), "%s description" % variant.id)
		assert_between(variant.chain.size(), 2, 4, "%s chain length" % variant.id)
		assert_gte(variant.fixes.size(), 1, "%s fixes" % variant.id)
		assert_gte(variant.prevention.size(), 1, "%s prevention" % variant.id)


func test_npc_ids_match_the_office_targets() -> void:
	# Linh and Trang already exist as interactables with these ids (specs/world-interaction).
	var ids: Array[StringName] = []
	for npc: CaseTemplate.Npc in _template.npcs:
		ids.append(npc.id)
	assert_has(ids, &"linh")
	assert_has(ids, &"trang")


# --- blame data (specs/case-generation: blame rules, values approved in PR #40) ---

func test_every_variant_has_blame_data_and_classifies_all_npcs() -> void:
	for variant: CaseTemplate.Variant in _template.variants:
		assert_false(variant.not_to_blame.is_empty(), "%s not_to_blame" % variant.id)
		assert_false(variant.responsible.is_empty(), "%s responsible" % variant.id)
		for npc: CaseTemplate.Npc in _template.npcs:
			var count: int = [variant.not_to_blame, variant.not_sole_blame, variant.may_blame] \
				.filter(func(list: Array[StringName]) -> bool: return list.has(npc.id)).size()
			assert_eq(count, 1, "%s: %s is in exactly one blame list" % [variant.id, npc.id])


func test_junior_who_followed_the_spec_is_not_to_blame() -> void:
	assert_has(_template.find_variant(&"chat_only_change").not_to_blame, &"minh")


func test_comtor_and_dev_lead_are_not_the_sole_culprits() -> void:
	var variant: CaseTemplate.Variant = _template.find_variant(&"lost_in_translation")
	assert_has(variant.not_sole_blame, &"hana")
	assert_has(variant.not_sole_blame, &"linh")
	assert_does_not_have(variant.not_to_blame, &"hana")


func test_polite_yes_has_two_responsible_lines() -> void:
	assert_eq(_template.find_variant(&"polite_yes").responsible.size(), 2)


func test_client_is_never_to_blame() -> void:
	for variant: CaseTemplate.Variant in _template.variants:
		assert_has(variant.not_to_blame, &"tanaka", "%s: tanaka" % variant.id)


func test_red_herring_implicates() -> void:
	var expected: Dictionary[StringName, Array] = {
		&"rh_junior_null_fix": [&"minh"],
		&"rh_late_regression_run": [&"trang"],
		&"rh_timezone_config": [&"linh"],
		&"rh_csv_encoding": [],
	}
	for fact: CaseTemplate.Fact in _template.red_herrings:
		assert_eq(fact.implicates as Array, expected[fact.id], "%s implicates" % fact.id)
