extends GutHookScript
## GUT pre-run hook (enable-ai-backend design D2): the shipped AI config points at the
## production backend, so every test starts from an offline copy with empty URLs. Tests
## that need a backend still set their own fake URL.


func run() -> void:
	var offline: AIConfig = GameState.ai_config.duplicate() as AIConfig
	offline.backend_url = ""
	offline.grade_url = ""
	GameState.ai_config = offline
