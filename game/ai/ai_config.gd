class_name AIConfig
extends Resource
## AI settings (specs/npc-ai-reply). Balance values: tune in playtests, log in
## playtest/tuning-log.md. The shipped URLs point at the production backend (deploy gate
## passed 2026-12-01); set them to "" to fall back to offline content. GUT runs offline
## through tests/gut_pre_run.gd.

## Full URL of POST /npc-reply. Empty means the game never calls the backend.
@export var backend_url: String = ""
## Real seconds to wait for a reply before falling back.
@export var timeout_seconds: float = 8.0
## Requests allowed per run; every sent request counts, whatever its result.
@export var run_call_budget: int = 40
## Full URL of POST /grade-report (specs/report-grading). Empty means keyword grading only.
@export var grade_url: String = ""
## Real seconds per grade attempt; above the backend's own 20 s grader timeout.
@export var grade_timeout_seconds: float = 25.0
