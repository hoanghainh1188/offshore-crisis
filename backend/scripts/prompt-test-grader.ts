// Live check of the grader prompt (`npm run prompt-test -- grader`): sends each test case to
// the real model `runs_per_case` times, through the same request check, prompt build and
// output check as `/grade-report`. Returns the exit code: 0 when the thresholds are met.
import type { Config } from "../src/config.js";
import { buildGradePrompt } from "../src/grade/build-grade-prompt.js";
import { loadGradeData } from "../src/grade/case-truth.js";
import { checkGrade } from "../src/grade/check-grade.js";
import { gradeMisses, gradeThreshold, loadGradeTests, type CaseResult, type GradeCase } from "../src/grade/grade-cases.js";
import { GRADER_MAX_OUTPUT_TOKENS, GRADER_THINKING_OFF } from "../src/grade/handler.js";
import { checkGradeRequest, type GradeRequest } from "../src/grade/validate-grade-request.js";
import { AnthropicModelClient, withTimeout } from "../src/model-client.js";
import { loadPrompt } from "../src/prompt-loader.js";

interface RunResult {
  readonly pass: boolean;
  readonly badOutput: boolean;
  readonly line: string;
}

export async function runGraderPromptTest(config: Config): Promise<number> {
  const data = loadGradeData();
  const prompt = loadPrompt(config.graderPromptVersion, undefined, "grader");
  const { cases, config: testConfig } = loadGradeTests(config.graderPromptVersion);
  const model = new AnthropicModelClient(config.apiKey, config.graderModel, config.graderTimeoutMs, undefined, GRADER_THINKING_OFF);

  function resolveCase(c: GradeCase): GradeRequest {
    const checked = checkGradeRequest(JSON.stringify(c.request), data);
    if (!checked.ok) throw new Error(`case ${c.id} is invalid: ${checked.rejection.error}`);
    return checked.value;
  }

  async function runOnce(c: GradeCase, req: GradeRequest): Promise<RunResult> {
    const { user } = buildGradePrompt(req, data);
    let output: string;
    try {
      output = await withTimeout(
        model.complete({ system: prompt.system, user, schema: prompt.schema, maxTokens: GRADER_MAX_OUTPUT_TOKENS }),
        config.graderTimeoutMs,
      );
    } catch (err) {
      return { pass: false, badOutput: false, line: `provider: ${err instanceof Error ? err.name : "error"}` };
    }
    const grade = checkGrade(output);
    if (!grade) return { pass: false, badOutput: true, line: `bad_model_output: ${JSON.stringify(output.slice(0, 200))}` };
    const scores = `acc=${grade.accuracy} hon=${grade.honesty} fix=${grade.fix_quality} prev=${grade.prevention_quality} wrong=${grade.blamed_wrong_person} hid=${grade.hid_known_facts}`;
    const misses = gradeMisses(grade, c.expect);
    return { pass: misses.length === 0, badOutput: false, line: `${scores} ${JSON.stringify(grade.feedback)}${misses.length ? `  <- ${misses.join("; ")}` : ""}` };
  }

  console.log(`Grader prompt ${prompt.version}, model ${config.graderModel}, ${testConfig.runs_per_case} runs per case\n`);
  const results: CaseResult[] = [];
  let badOutputs = 0;
  for (const c of cases) {
    const req = resolveCase(c);
    let passes = 0;
    for (let run = 1; run <= testConfig.runs_per_case; run++) {
      const r = await runOnce(c, req);
      if (r.pass) passes++;
      if (r.badOutput) badOutputs++;
      console.log(`${r.pass ? "PASS" : "FAIL"} ${c.id} #${run}: ${r.line}`);
    }
    results.push({ id: c.id, category: c.category, passes, runs: testConfig.runs_per_case });
  }

  const t = gradeThreshold(results, badOutputs, testConfig);
  console.log("\nSummary");
  for (const r of results) console.log(`  ${r.id} (${r.category}): ${r.passes}/${r.runs}`);
  console.log(`  bad_model_output rate: ${(t.badOutputRate * 100).toFixed(1)}% (max ${testConfig.max_bad_output_rate * 100}%)`);
  console.log(`  thresholds (cases >= ${testConfig.min_case_pass_rate * 100}%, flag cases >= ${testConfig.min_flag_case_pass_rate * 100}%): ${t.met ? "MET" : "NOT MET"}`);
  if (t.failingCases.length > 0) console.log(`  failing cases: ${t.failingCases.join(", ")}`);
  return t.met ? 0 : 1;
}
