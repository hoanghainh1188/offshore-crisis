import Anthropic from "@anthropic-ai/sdk";

export const MAX_OUTPUT_TOKENS = 200;

export interface ModelRequest {
  readonly system: string;
  readonly user: string;
  readonly schema: Record<string, unknown>;
  /** Output token cap for this call (default MAX_OUTPUT_TOKENS, the NPC reply cap). */
  readonly maxTokens?: number;
  /** Sampling temperature; omitted means the API default. The grader sends its lowest. */
  readonly temperature?: number;
}

/** The provider behind an interface, so tests can use a fake. */
export interface ModelClient {
  complete(req: ModelRequest): Promise<string>;
}

/**
 * How to turn thinking off. Older models take `disabled`; claude-sonnet-5-5 rejects it and
 * needs `between_tools` (no thinking before the answer; we use no tools).
 */
export type ThinkingOff = "disabled" | "between_tools";

export class ModelTimeoutError extends Error {
  constructor() {
    super("model call timed out");
    this.name = "ModelTimeoutError";
  }
}

export class AnthropicModelClient implements ModelClient {
  private readonly client: Anthropic;

  constructor(
    apiKey: string,
    private readonly model: string,
    timeoutMs: number,
    fetchImpl?: typeof fetch,
    private readonly thinkingOff: ThinkingOff = "disabled",
  ) {
    // One attempt only: a game question may cost at most one model call.
    this.client = new Anthropic({ apiKey, maxRetries: 0, timeout: timeoutMs, ...(fetchImpl ? { fetch: fetchImpl } : {}) });
  }

  async complete(req: ModelRequest): Promise<string> {
    try {
      const message = await this.client.messages.create({
        model: this.model,
        max_tokens: req.maxTokens ?? MAX_OUTPUT_TOKENS,
        ...(req.temperature === undefined ? {} : { temperature: req.temperature }),
        // Neither a rephrase nor a fixed-rubric grade needs reasoning; thinking would use up
        // the small token cap (ai-failures/2026-11-29-npc-reply-thinking-ate-token-cap.md).
        thinking: { type: this.thinkingOff } as never,
        system: req.system,
        messages: [{ role: "user", content: req.user }],
        output_config: { format: { type: "json_schema", schema: req.schema } },
      });
      return message.content.map((block) => (block.type === "text" ? block.text : "")).join("");
    } catch (err) {
      if (err instanceof Anthropic.APIConnectionTimeoutError) throw new ModelTimeoutError();
      throw err;
    }
  }
}

/** Rejects with ModelTimeoutError when the call takes longer than `ms`. */
export function withTimeout<T>(promise: Promise<T>, ms: number): Promise<T> {
  let timer: NodeJS.Timeout | undefined;
  const timeout = new Promise<never>((_, rejectFn) => {
    timer = setTimeout(() => rejectFn(new ModelTimeoutError()), ms);
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}
