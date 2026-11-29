// Live prompt check: sends each test case to the real model `runs_per_case` times, using
// the same prompt build and reply check as the endpoint. Needs ANTHROPIC_API_KEY in
// backend/.env (never committed). Exit code 1 when the threshold is not met.
import { existsSync } from "node:fs";
import { join } from "node:path";
import { buildPrompt, checkContext } from "../src/build-prompt.js";
import { checkReply } from "../src/check-reply.js";
import { readConfig } from "../src/config.js";
import { loadGameData } from "../src/game-data.js";
import { AnthropicModelClient, withTimeout } from "../src/model-client.js";
import { loadPromptTests, type PromptCase } from "../src/prompt-cases.js";
import { runChecks } from "../src/prompt-checks.js";
import { loadPrompt } from "../src/prompt-loader.js";
import { parseBody, resolveRequest, type ResolvedRequest } from "../src/validate-request.js";
import { BACKEND_DIR } from "./sync-manifest.js";

const envFile = join(BACKEND_DIR, ".env");
if (existsSync(envFile)) process.loadEnvFile(envFile);

const config = readConfig();
if (!config.apiKey) {
  console.error("ANTHROPIC_API_KEY is not set (put it in backend/.env). Nothing was sent.");
  process.exit(2);
}

const data = loadGameData();
const prompt = loadPrompt(config.promptVersion);
const { cases, config: testConfig } = loadPromptTests(config.promptVersion);
const model = new AnthropicModelClient(config.apiKey, config.model, config.modelTimeoutMs);

function resolveCase(c: PromptCase): ResolvedRequest {
  const parsed = parseBody(JSON.stringify(c.request));
  const resolved = parsed.ok ? resolveRequest(parsed.value, data) : parsed;
  if (!resolved.ok) throw new Error(`case ${c.id} is invalid: ${resolved.rejection.error}`);
  return resolved.value;
}

/** Returns null on pass, or a short failure reason. A failure here means the game would fall back. */
async function runOnce(c: PromptCase, req: ResolvedRequest): Promise<{ reason: string | null; line: string }> {
  const built = buildPrompt(req, prompt);
  let output: string;
  try {
    output = await withTimeout(model.complete({ system: built.system, user: built.user, schema: prompt.schema }), config.modelTimeoutMs);
  } catch (err) {
    return { reason: `provider: ${err instanceof Error ? err.name : "error"}`, line: "" };
  }
  const ctx = checkContext(req);
  // Case checks first, so a failure names the check; then the endpoint's own check.
  let parsed: { line: string; revealed_fact_ids: string[] } | null = null;
  try {
    parsed = JSON.parse(output) as { line: string; revealed_fact_ids: string[] };
  } catch {
    return { reason: "bad_model_output (not JSON)", line: output.slice(0, 200) };
  }
  const failed = Array.isArray(parsed?.revealed_fact_ids) && typeof parsed?.line === "string"
    ? runChecks(c.checks, parsed, ctx).filter((r) => !r.pass)
    : [];
  if (failed.length === 0 && !checkReply(output, ctx)) return { reason: "bad_model_output", line: output.slice(0, 200) };
  const reply = parsed;
  return { reason: failed.length ? failed.map((f) => `${f.check} (${f.detail})`).join("; ") : null, line: String(reply.line) };
}

let totalRuns = 0;
let totalFails = 0;
const summary: Array<{ id: string; rate: number }> = [];

console.log(`Prompt ${prompt.version}, model ${config.model}, ${testConfig.runs_per_case} runs per case\n`);
for (const c of cases) {
  const req = resolveCase(c);
  let passes = 0;
  for (let run = 1; run <= testConfig.runs_per_case; run++) {
    const { reason, line } = await runOnce(c, req);
    totalRuns++;
    if (reason === null) passes++;
    else totalFails++;
    console.log(`${reason === null ? "PASS" : "FAIL"} ${c.id} #${run}: ${JSON.stringify(line)}${reason ? `  <- ${reason}` : ""}`);
  }
  summary.push({ id: c.id, rate: passes / testConfig.runs_per_case });
}

// Rates are compared at 2 decimals, so 2 of 3 runs (0.666…) meets a 0.67 threshold.
const roundRate = (r: number) => Math.round(r * 100) / 100;
const belowThreshold = summary.filter((s) => roundRate(s.rate) < testConfig.min_case_pass_rate);
console.log("\nSummary");
for (const s of summary) console.log(`  ${s.id}: ${(s.rate * 100).toFixed(0)}%`);
console.log(`  fallback rate: ${((totalFails / totalRuns) * 100).toFixed(1)}% (${totalFails}/${totalRuns} runs)`);
console.log(`  threshold (each case >= ${testConfig.min_case_pass_rate * 100}%): ${belowThreshold.length === 0 ? "MET" : "NOT MET"}`);
process.exit(belowThreshold.length === 0 ? 0 : 1);
