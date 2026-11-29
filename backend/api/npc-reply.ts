// Vercel Function entry for POST /npc-reply (rewritten from /npc-reply in vercel.json).
import { readConfig } from "../src/config.js";
import { loadGameData } from "../src/game-data.js";
import { createHandler } from "../src/handler.js";
import { AnthropicModelClient } from "../src/model-client.js";
import { loadPrompt } from "../src/prompt-loader.js";

let handler: ((request: Request) => Promise<Response>) | null = null;

function getHandler(): (request: Request) => Promise<Response> {
  if (handler) return handler;
  const config = readConfig();
  handler = createHandler({
    config,
    data: loadGameData(),
    prompt: loadPrompt(config.promptVersion),
    model: config.apiKey ? new AnthropicModelClient(config.apiKey, config.model, config.modelTimeoutMs) : null,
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
      console.log(`npc-reply status=500 error=startup_failed cause=${JSON.stringify(cause)}`);
      return Response.json({ ok: false, error: "internal_error" }, { status: 500 });
    }
  },
};
