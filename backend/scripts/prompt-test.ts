// Live prompt check: `npm run prompt-test` (NPC replies) or `npm run prompt-test -- grader`.
// Needs ANTHROPIC_API_KEY in backend/.env (never committed). Exit codes: 0 thresholds met,
// 1 not met, 2 nothing was sent (no key or unknown prompt name).
import { existsSync } from "node:fs";
import { join } from "node:path";
import { readConfig } from "../src/config.js";
import { runGraderPromptTest } from "./prompt-test-grader.js";
import { runNpcPromptTest } from "./prompt-test-npc.js";
import { BACKEND_DIR } from "./sync-manifest.js";

const RUNNERS = { "npc-reply": runNpcPromptTest, grader: runGraderPromptTest } as const;
type PromptName = keyof typeof RUNNERS;

const name = process.argv[2] ?? "npc-reply";
if (!(name in RUNNERS)) {
  console.error(`Unknown prompt "${name}". Use one of: ${Object.keys(RUNNERS).join(", ")}. Nothing was sent.`);
  process.exit(2);
}

const envFile = join(BACKEND_DIR, ".env");
if (existsSync(envFile)) process.loadEnvFile(envFile);

const config = readConfig();
if (!config.apiKey) {
  console.error("ANTHROPIC_API_KEY is not set (put it in backend/.env). Nothing was sent.");
  process.exit(2);
}

process.exit(await RUNNERS[name as PromptName](config));
