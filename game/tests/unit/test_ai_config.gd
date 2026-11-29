extends GutTest
## AI settings are data (specs/npc-ai-reply).


func test_shipped_config_has_safe_defaults() -> void:
	var config: AIConfig = load("res://ai/ai_config.tres") as AIConfig
	assert_not_null(config)
	assert_eq(config.backend_url, "", "ships with no backend until the deploy gate")
	assert_eq(config.timeout_seconds, 8.0)
	assert_eq(config.run_call_budget, 40)
