// Vercel Function entry for POST /grade-report (rewritten from /grade-report in vercel.json).
import { readConfig } from "../src/config.js";
import { loadGradeData } from "../src/grade/case-truth.js";
import { createGradeHandler, GRADER_THINKING_OFF } from "../src/grade/handler.js";
import { AnthropicModelClient } from "../src/model-client.js";
import { loadPrompt } from "../src/prompt-loader.js";

let handler: ((request: Request) => Promise<Response>) | null = null;

function getHandler(): (request: Request) => Promise<Response> {
  if (handler) return handler;
  const config = readConfig();
  handler = createGradeHandler({
    config,
    data: loadGradeData(),
    prompt: loadPrompt(config.graderPromptVersion, undefined, "grader"),
    model: config.apiKey ? new AnthropicModelClient(config.apiKey, config.graderModel, config.graderTimeoutMs, undefined, GRADER_THINKING_OFF) : null,
    log: (line) => console.log(line),
  });
  return handler;
}

export default {
  async fetch(request: Request): Promise<Response> {
    try {
      return await getHandler()(request);
    } catch (err) {
      // Startup failed (bad prompt version or data). Log the cause, never return it.
      const cause = err instanceof Error ? `${err.name}: ${err.message}`.slice(0, 200) : "unknown";
      console.log(`grade-report status=500 error=startup_failed cause=${JSON.stringify(cause)}`);
      return Response.json({ ok: false, error: "internal_error" }, { status: 500 });
    }
  },
};
