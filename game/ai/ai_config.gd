class_name AIConfig
extends Resource
## AI settings (specs/npc-ai-reply). Balance values: tune in playtests, log in
## playtest/tuning-log.md. backend_url stays empty until the deploy gate is confirmed.

## Full URL of POST /npc-reply. Empty means the game never calls the backend.
@export var backend_url: String = ""
## Real seconds to wait for a reply before falling back.
@export var timeout_seconds: float = 8.0
## Requests allowed per run; every sent request counts, whatever its result.
@export var run_call_budget: int = 40
