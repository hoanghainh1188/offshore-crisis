extends GutTest
## AI settings are data (specs/npc-ai-reply, specs/report-grading).

const SHIPPED_PATH: String = "res://ai/ai_config.tres"
const NPC_URL: String = "https://offshore-crisis-backend.vercel.app/npc-reply"
const GRADE_URL: String = "https://offshore-crisis-backend.vercel.app/grade-report"


func _shipped() -> AIConfig:
	return load(SHIPPED_PATH) as AIConfig


func test_shipped_config_keeps_its_tuning() -> void:
	var config: AIConfig = _shipped()
	assert_not_null(config)
	assert_eq(config.timeout_seconds, 8.0)
	assert_eq(config.run_call_budget, 40)
	assert_eq(config.grade_timeout_seconds, 25.0)


func test_shipped_npc_reply_address() -> void:
	var url: String = _shipped().backend_url
	assert_eq(url, NPC_URL)
	assert_true(url.begins_with("https://"), "NPC reply address uses https")
	assert_true(url.ends_with("/npc-reply"), "NPC reply address hits /npc-reply")


func test_shipped_grade_address_shares_the_host() -> void:
	var config: AIConfig = _shipped()
	assert_eq(config.grade_url, GRADE_URL)
	assert_true(config.grade_url.begins_with("https://"), "grade address uses https")
	assert_true(config.grade_url.ends_with("/grade-report"), "grade address hits /grade-report")
	assert_eq(_host(config.grade_url), _host(config.backend_url), "both endpoints on one host")


func _host(url: String) -> String:
	return url.trim_prefix("https://").get_slice("/", 0)
