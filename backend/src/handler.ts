// POST /npc-reply. Order: method → origin → body → ids → config → one model call → check.
import { buildPrompt, checkContext } from "./build-prompt.js";
import { checkReply, type NpcReply } from "./check-reply.js";
import type { Config } from "./config.js";
import type { GameData } from "./game-data.js";
import { fail, gate, providerDetail, serve, type Outcome } from "./http.js";
import { ModelTimeoutError, withTimeout, type ModelClient } from "./model-client.js";
import type { PromptFiles } from "./prompt-loader.js";
import { MAX_BODY_BYTES, parseBody, resolveRequest } from "./validate-request.js";

export interface HandlerDeps {
  readonly config: Config;
  readonly data: GameData;
  readonly prompt: PromptFiles;
  /** null when no API key is configured. */
  readonly model: ModelClient | null;
  readonly log: (line: string) => void;
}

type ReplyBody = { ok: true; reply: NpcReply };

async function callModel(deps: HandlerDeps, text: string): Promise<Outcome<ReplyBody>> {
  const parsed = parseBody(text);
  if (!parsed.ok) return fail(parsed.rejection);
  const resolved = resolveRequest(parsed.value, deps.data);
  if (!resolved.ok) return fail(resolved.rejection);
  if (!deps.config.apiKey || !deps.model) return fail({ status: 503, error: "not_configured" });

  const built = buildPrompt(resolved.value, deps.prompt);
  let output: string;
  try {
    output = await withTimeout(
      deps.model.complete({ system: built.system, user: built.user, schema: deps.prompt.schema }),
      deps.config.modelTimeoutMs,
    );
  } catch (err) {
    if (err instanceof ModelTimeoutError) return fail({ status: 504, error: "timeout" });
    return { ...fail({ status: 502, error: "provider_error" }), logDetail: providerDetail(err) };
  }

  const reply = checkReply(output, checkContext(resolved.value));
  return reply ? { status: 200, body: { ok: true, reply } } : fail({ status: 502, error: "bad_model_output" });
}

export function createHandler(deps: HandlerDeps): (request: Request) => Promise<Response> {
  return serve<ReplyBody>("npc-reply", deps.log, async (request) => {
    const { headers, stop } = gate(request, deps.config.allowedOrigins, MAX_BODY_BYTES);
    if (stop) return { outcome: stop, headers };
    return { outcome: await callModel(deps, await request.text()), headers };
  });
}
