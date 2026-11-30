// POST /grade-report. Order: method → origin → body → ids → config → one model call → check.
// The game owns the single retry; this endpoint never calls the model twice.
import type { Config } from "../config.js";
import { fail, gate, providerDetail, serve, type Outcome } from "../http.js";
import { ModelTimeoutError, withTimeout, type ModelClient, type ThinkingOff } from "../model-client.js";
import type { PromptFiles } from "../prompt-loader.js";
import { buildGradePrompt } from "./build-grade-prompt.js";
import type { GradeData } from "./case-truth.js";
import { checkGrade, type Grade } from "./check-grade.js";
import { MAX_GRADE_BODY_BYTES, checkGradeRequest } from "./validate-grade-request.js";

/** Seven short fields fit well inside this; a longer answer is cut off and fails the check. */
export const GRADER_MAX_OUTPUT_TOKENS = 600;
/**
 * The grader model (claude-sonnet-5-5) rejects `temperature`, so the API default is the
 * lowest it accepts, and it needs `between_tools` to turn thinking off
 * (ai-failures/2026-11-30-grader-request-rejected.md).
 */
export const GRADER_THINKING_OFF: ThinkingOff = "between_tools";

export interface GradeHandlerDeps {
  readonly config: Config;
  readonly data: GradeData;
  readonly prompt: PromptFiles;
  /** null when no API key is configured. */
  readonly model: ModelClient | null;
  readonly log: (line: string) => void;
}

type GradeBody = { ok: true; grade: Grade };

async function grade(deps: GradeHandlerDeps, text: string): Promise<Outcome<GradeBody>> {
  const checked = checkGradeRequest(text, deps.data);
  if (!checked.ok) return fail(checked.rejection);
  if (!deps.config.apiKey || !deps.model) return fail({ status: 503, error: "not_configured" });

  const built = buildGradePrompt(checked.value, deps.data);
  let output: string;
  try {
    output = await withTimeout(
      deps.model.complete({
        system: deps.prompt.system,
        user: built.user,
        schema: deps.prompt.schema,
        maxTokens: GRADER_MAX_OUTPUT_TOKENS,
      }),
      deps.config.graderTimeoutMs,
    );
  } catch (err) {
    if (err instanceof ModelTimeoutError) return fail({ status: 504, error: "timeout" });
    return { ...fail({ status: 502, error: "provider_error" }), logDetail: providerDetail(err) };
  }

  const result = checkGrade(output);
  return result ? { status: 200, body: { ok: true, grade: result } } : fail({ status: 502, error: "bad_model_output" });
}

export function createGradeHandler(deps: GradeHandlerDeps): (request: Request) => Promise<Response> {
  return serve<GradeBody>("grade-report", deps.log, async (request) => {
    const { headers, stop } = gate(request, deps.config.allowedOrigins, MAX_GRADE_BODY_BYTES);
    if (stop) return { outcome: stop, headers };
    return { outcome: await grade(deps, await request.text()), headers };
  });
}
