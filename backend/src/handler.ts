// POST /npc-reply. Order: method → origin → body → ids → config → one model call → check.
import { buildPrompt, checkContext } from "./build-prompt.js";
import { checkReply, type NpcReply } from "./check-reply.js";
import type { Config } from "./config.js";
import { corsHeaders, isAllowedOrigin } from "./cors.js";
import type { ErrorCode, Rejection } from "./errors.js";
import type { GameData } from "./game-data.js";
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

interface Outcome {
  readonly status: number;
  readonly body: { ok: true; reply: NpcReply } | { ok: false; error: ErrorCode };
  /** Safe extra log fields (never message text, body, prompt or key). */
  readonly logDetail?: string;
}

/** Headers on every response, so no cache can serve one origin's answer to another. */
const BASE_HEADERS: Record<string, string> = { Vary: "Origin", "Cache-Control": "no-store" };

/** HTTP status and class name of a provider error: enough to tell a bad key from an outage. */
function providerDetail(err: unknown): string {
  const status = (err as { status?: unknown } | null)?.status;
  const name = err instanceof Error ? err.name : "unknown";
  return `provider_status=${typeof status === "number" ? status : "-"} provider_error_class=${name.replace(/[^\w]/g, "")}`;
}

const fail = (r: Rejection): Outcome => ({ status: r.status, body: { ok: false, error: r.error } });

function respond(outcome: Outcome, headers: Record<string, string>): Response {
  return Response.json(outcome.body, { status: outcome.status, headers });
}

async function callModel(deps: HandlerDeps, text: string): Promise<Outcome> {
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

async function handle(deps: HandlerDeps, request: Request): Promise<{ outcome: Outcome; headers: Record<string, string> }> {
  const origin = request.headers.get("Origin");
  const allowed = isAllowedOrigin(origin, deps.config.allowedOrigins);
  const headers = allowed ? { ...corsHeaders(origin), ...BASE_HEADERS } : { ...BASE_HEADERS };

  if (request.method === "OPTIONS") {
    return { outcome: allowed ? { status: 204, body: { ok: false, error: "method_not_allowed" } } : fail({ status: 403, error: "forbidden_origin" }), headers };
  }
  if (request.method !== "POST") {
    return { outcome: fail({ status: 405, error: "method_not_allowed" }), headers: { ...headers, Allow: "POST, OPTIONS" } };
  }
  if (!allowed) return { outcome: fail({ status: 403, error: "forbidden_origin" }), headers };

  // Early reject on a declared size. Without Content-Length, request.text() reads the whole
  // body before parseBody checks it; Vercel's 4.5 MB request limit bounds that case.
  const declared = Number(request.headers.get("Content-Length") ?? "0");
  if (declared > MAX_BODY_BYTES) return { outcome: fail({ status: 413, error: "too_large" }), headers };

  return { outcome: await callModel(deps, await request.text()), headers };
}

export function createHandler(deps: HandlerDeps): (request: Request) => Promise<Response> {
  return async (request) => {
    const started = Date.now();
    let outcome: Outcome = fail({ status: 500, error: "internal_error" });
    let headers: Record<string, string> = { ...BASE_HEADERS };
    try {
      ({ outcome, headers } = await handle(deps, request));
    } catch {
      // Unexpected bug: keep the generic 500 and log only the code below.
    }
    const error = outcome.body.ok ? "-" : outcome.body.error;
    const detail = outcome.logDetail ? ` ${outcome.logDetail}` : "";
    deps.log(`npc-reply method=${request.method} status=${outcome.status} error=${error} ms=${Date.now() - started}${detail}`);
    if (outcome.status === 204) return new Response(null, { status: 204, headers });
    return respond(outcome, headers);
  };
}
