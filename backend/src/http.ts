// HTTP pieces shared by every endpoint: CORS gate, error envelope, provider detail and the
// one log line per request. Endpoint handlers only add their own body → model → check steps.
import { corsHeaders, isAllowedOrigin } from "./cors.js";
import type { ErrorCode, Rejection } from "./errors.js";

export type ErrorBody = { readonly ok: false; readonly error: ErrorCode };

export interface Outcome<B> {
  readonly status: number;
  readonly body: B | ErrorBody;
  /** Safe extra log fields (never request text, model output, prompt or key). */
  readonly logDetail?: string;
}

/** Headers on every response, so no cache can serve one origin's answer to another. */
export const BASE_HEADERS: Readonly<Record<string, string>> = { Vary: "Origin", "Cache-Control": "no-store" };

export const fail = (r: Rejection): Outcome<never> => ({ status: r.status, body: { ok: false, error: r.error } });

/** HTTP status and class name of a provider error: enough to tell a bad key from an outage. */
export function providerDetail(err: unknown): string {
  const status = (err as { status?: unknown } | null)?.status;
  const name = err instanceof Error ? err.name : "unknown";
  return `provider_status=${typeof status === "number" ? status : "-"} provider_error_class=${name.replace(/[^\w]/g, "")}`;
}

export interface Gated {
  readonly headers: Record<string, string>;
  /** Set when the request must stop here (preflight, wrong method, origin, declared size). */
  readonly stop: Outcome<never> | null;
}

/** Method → origin → declared size. Runs before any body is read. */
export function gate(request: Request, allowedOrigins: readonly string[], maxBodyBytes: number): Gated {
  const origin = request.headers.get("Origin");
  const allowed = isAllowedOrigin(origin, allowedOrigins);
  const headers = allowed ? { ...corsHeaders(origin), ...BASE_HEADERS } : { ...BASE_HEADERS };

  if (request.method === "OPTIONS") {
    return { headers, stop: allowed ? { status: 204, body: { ok: false, error: "method_not_allowed" } } : fail({ status: 403, error: "forbidden_origin" }) };
  }
  if (request.method !== "POST") {
    return { headers: { ...headers, Allow: "POST, OPTIONS" }, stop: fail({ status: 405, error: "method_not_allowed" }) };
  }
  if (!allowed) return { headers, stop: fail({ status: 403, error: "forbidden_origin" }) };

  // Early reject on a declared size. Without Content-Length, request.text() reads the whole
  // body before the endpoint checks it; Vercel's 4.5 MB request limit bounds that case.
  const declared = Number(request.headers.get("Content-Length") ?? "0");
  if (declared > maxBodyBytes) return { headers, stop: fail({ status: 413, error: "too_large" }) };
  return { headers, stop: null };
}

/**
 * Wraps an endpoint: catches bugs as a generic 500, writes exactly one log line
 * (`<name> method= status= error= ms=`) and turns the outcome into a Response.
 */
export function serve<B extends { ok: true }>(
  name: string,
  log: (line: string) => void,
  handle: (request: Request) => Promise<{ outcome: Outcome<B>; headers: Record<string, string> }>,
): (request: Request) => Promise<Response> {
  return async (request) => {
    const started = Date.now();
    let outcome: Outcome<B> = fail({ status: 500, error: "internal_error" });
    let headers: Record<string, string> = { ...BASE_HEADERS };
    try {
      ({ outcome, headers } = await handle(request));
    } catch {
      // Unexpected bug: keep the generic 500 and log only the code below.
    }
    const error = outcome.body.ok ? "-" : outcome.body.error;
    const detail = outcome.logDetail ? ` ${outcome.logDetail}` : "";
    log(`${name} method=${request.method} status=${outcome.status} error=${error} ms=${Date.now() - started}${detail}`);
    if (outcome.status === 204) return new Response(null, { status: 204, headers });
    return Response.json(outcome.body, { status: outcome.status, headers });
  };
}
