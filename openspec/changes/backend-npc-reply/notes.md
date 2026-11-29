# Notes — backend-npc-reply

## 2026-11-29 — Proposal

- Created `backend-npc-reply` (owner: Claude Code): proposal, three spec deltas (`ai-backend`, `npc-ai-reply`, modified `npc-dialogue`), design and tasks; `openspec validate --strict` passes.
- Key decision (D1): the game decides the reveal; an AI line is used only when its kept fact tags equal the expected reveal, otherwise the pre-written line is shown.
- Proposal opened as a PR for Harry's review; implementation (`/opsx:apply`) waits for approval and will land on the same branch.
