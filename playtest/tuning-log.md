# Tuning Log

Balance numbers, text fixes and asset swaps that do not need an OpenSpec change.

| Date | What changed | Old → New | Why |
|---|---|---|---|
| 2026-11-27 | Run clock: investigation countdown added. Tune `investigation_seconds` in `game/run/run_tuning.tres` | — → 900 s (15:00) | GDD §4 default; real limit (12/15/20 min) decided after the first playtest |
| 2026-11-28 | Dialogue: each new question moves the office clock forward. Tune `question_cost_minutes` in `game/dialogue/dialogue_tuning.tres` | — → 15 in-game minutes (≈28 s of a 15:00 run) | GDD §7 default; check time pressure in the first playtest |
| 2026-11-28 | Font: added ✓ (U+2713, dialogue asked-question mark) to `game/fonts/noto_sans_jp_subset.ttf`; `tools/subset_jp_font.py` now keeps non-ASCII marks from game scripts, and `test_jp_font_coverage.gd` checks them | ✓ drew as a missing-glyph box on web → real ✓ | Web build has no system font fallback (clue-board web walk-through) |
| 2026-11-29 | Text: Linh's defensive "holds" line for `linh_client_changes` in `game/dialogue/dialogue_offline.json` | 4 sentences ("…I wrote 'OK, will do'. I meant to update the spec.") → 2 sentences ("…and I wrote 'OK, will do', meaning to update the spec.") | The AI rephrase must fit in 2 sentences; the 4-sentence base line caused live prompt-check failures (PR #31 review). Same facts. |
| 2026-11-30 | Grading: keyword lists for the fallback grade in `game/report/grade_keywords.json` (English, Japanese, Vietnamese incl. diacritic-free spellings); `grade_timeout_seconds` in `game/ai/ai_config.tres` | — → first pass; — → 25 s | `game-report-grading` (#11). Tune keywords by comparing `code_hid=` with the AI `hid=` in `[grade]` logs during playtests. |
| 2026-12-01 | AI backend on: `backend_url` and `grade_url` in `game/ai/ai_config.tres` | `""` → `https://offshore-crisis-backend.vercel.app/npc-reply` and `/grade-report` | `enable-ai-backend` (#48), after the deploy gate. Rollback: set both to `""`. Not a tuning value; logged so playtests know which runs used the AI. |
| 2026-12-09 | Font: added Vietnamese Latin Extended-A/B/Additional (and available combining marks) to `game/fonts/noto_sans_jp_subset.ttf` (`304 KB` → `333 KB`); `test_jp_font_coverage.gd` checks Vietnamese glyphs | Vietnamese diacritics drew as missing-glyph boxes on web → full precomposed Vietnamese coverage | Issue #42: web build has no system font fallback and reports in Vietnamese are graded without penalty (#37). |
| 2026-12-09 | Text: `follow_up_required.summary` in `game/run/ending/endings_data.json` | "Expect a tough follow-up review." → "Tanaka-san asks for a revised prevention plan (再発防止) next week and will watch closely." | PR #58 review: match Harry's decision for the Follow-up Required ending. |
