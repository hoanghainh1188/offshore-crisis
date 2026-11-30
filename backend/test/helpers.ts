import { createHandler, type HandlerDeps } from "../src/handler.js";
import type { ModelClient, ModelRequest } from "../src/model-client.js";
import { loadGameData } from "../src/game-data.js";
import { loadPrompt } from "../src/prompt-loader.js";
import type { Config } from "../src/config.js";

export const ALLOWED_ORIGIN = "http://localhost:8060";

export const VALID_HELD = {
  template_id: "wrong_delivery",
  npc_id: "linh",
  attitude: "defensive",
  question_id: "linh_ticket_wording",
  fact_id: "fact_lit_ticket_calendar",
  history: [],
} as const;

export const VALID_NOT_HELD = { ...VALID_HELD, fact_id: null } as const;

/** A fake model that records calls and returns a fixed text or throws. */
export class FakeModel implements ModelClient {
  readonly calls: ModelRequest[] = [];
  constructor(private readonly behaviour: () => Promise<string>) {}
  async complete(req: ModelRequest): Promise<string> {
    this.calls.push(req);
    return this.behaviour();
  }
}

export function replyText(line: string, ids: string[]): string {
  return JSON.stringify({ line, revealed_fact_ids: ids });
}

export const TEST_CONFIG: Config = {
  apiKey: "test-key-not-real",
  model: "claude-haiku-5-5",
  promptVersion: "v1",
  allowedOrigins: [ALLOWED_ORIGIN],
  modelTimeoutMs: 7000,
  graderModel: "claude-sonnet-5-5",
  graderPromptVersion: "v1",
  graderTimeoutMs: 20000,
};

export function makeHandler(model: FakeModel, overrides: Partial<HandlerDeps> = {}) {
  const logs: string[] = [];
  const handler = createHandler({
    config: TEST_CONFIG,
    data: loadGameData(),
    prompt: loadPrompt("v1"),
    model,
    log: (line) => logs.push(line),
    ...overrides,
  });
  return { handler, logs };
}

export function post(
  body: unknown,
  headers: Record<string, string> = { Origin: ALLOWED_ORIGIN },
): Request {
  const text = typeof body === "string" ? body : JSON.stringify(body);
  return new Request("http://localhost/npc-reply", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: text,
  });
}

export async function json(res: Response): Promise<Record<string, unknown>> {
  return (await res.json()) as Record<string, unknown>;
}
