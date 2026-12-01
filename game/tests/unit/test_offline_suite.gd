extends GutTest
## The suite must never reach the real backend (enable-ai-backend design D2/D3).
## tests/gut_pre_run.gd swaps GameState.ai_config for an offline copy before any test runs.

const SHIPPED_PATH: String = "res://ai/ai_config.tres"


func test_suite_runs_with_an_offline_ai_config() -> void:
	var config: AIConfig = GameState.ai_config
	assert_ne(config.resource_path, SHIPPED_PATH, "the shipped config is replaced by the pre-run script")
	assert_eq(config.backend_url, "", "no NPC reply request leaves the test run")
	assert_eq(config.grade_url, "", "no grade request leaves the test run")


func test_offline_copy_keeps_the_shipped_tuning() -> void:
	var shipped: AIConfig = load(SHIPPED_PATH) as AIConfig
	var config: AIConfig = GameState.ai_config
	assert_eq(config.timeout_seconds, shipped.timeout_seconds)
	assert_eq(config.run_call_budget, shipped.run_call_budget)
	assert_eq(config.grade_timeout_seconds, shipped.grade_timeout_seconds)
