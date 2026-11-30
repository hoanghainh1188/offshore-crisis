# Notes — enable-ai-backend

### 2026-12-01 — proposed
- Deploy gate passed: production `/grade-report` and `/npc-reply` answer 200 for an allowed origin and 403 otherwise; Harry set the Anthropic spend limit.
- Found 9 test files that use the real `GameState.ai_config`; a GUT pre-run script keeps them offline (design D2).
- `openspec validate --strict` passes; waiting for an "Approved" PR comment before `/opsx:apply`.
