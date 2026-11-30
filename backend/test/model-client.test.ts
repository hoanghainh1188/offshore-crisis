import { describe, expect, it } from "vitest";
import { AnthropicModelClient, MAX_OUTPUT_TOKENS } from "../src/model-client.js";

function fakeFetch(status: number, body: unknown) {
  const calls: Array<Record<string, unknown>> = [];
  const impl = (async (_url: unknown, init?: RequestInit) => {
    calls.push(JSON.parse(String(init?.body)) as Record<string, unknown>);
    return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
  }) as typeof fetch;
  return { impl, calls };
}

const message = {
  id: "msg_1", type: "message", role: "assistant", model: "m", stop_reason: "end_turn", stop_sequence: null,
  content: [{ type: "text", text: '{"line":"Hi.","revealed_fact_ids":[]}' }],
  usage: { input_tokens: 1, output_tokens: 1 },
};

describe("AnthropicModelClient", () => {
  it("sends the token cap, no thinking, the schema and the configured model", async () => {
    const { impl, calls } = fakeFetch(200, message);
    const client = new AnthropicModelClient("k", "claude-haiku-5-5", 1000, impl);
    const text = await client.complete({ system: "S", user: "U", schema: { type: "object" } });
    expect(text).toBe('{"line":"Hi.","revealed_fact_ids":[]}');
    expect(calls).toHaveLength(1);
    expect(calls[0]).toMatchObject({
      model: "claude-haiku-5-5",
      max_tokens: MAX_OUTPUT_TOKENS,
      thinking: { type: "disabled" },
      system: "S",
      output_config: { format: { type: "json_schema", schema: { type: "object" } } },
    });
    expect(MAX_OUTPUT_TOKENS).toBe(200);
  });

  it("sends no temperature by default and the per-call token cap and temperature when given", async () => {
    const { impl, calls } = fakeFetch(200, message);
    const client = new AnthropicModelClient("k", "m", 1000, impl);
    await client.complete({ system: "S", user: "U", schema: {} });
    await client.complete({ system: "S", user: "U", schema: {}, maxTokens: 600, temperature: 0 });
    expect(calls[0]).not.toHaveProperty("temperature");
    expect(calls[0]).toMatchObject({ max_tokens: 200 });
    expect(calls[1]).toMatchObject({ max_tokens: 600, temperature: 0 });
  });

  it("sends the configured thinking-off mode for models that reject disabled", async () => {
    const { impl, calls } = fakeFetch(200, message);
    const client = new AnthropicModelClient("k", "m", 1000, impl, "between_tools");
    await client.complete({ system: "S", user: "U", schema: {} });
    expect(calls[0]).toMatchObject({ thinking: { type: "between_tools" } });
  });

  it("does not retry a failed call", async () => {
    const { impl, calls } = fakeFetch(500, { type: "error", error: { type: "api_error", message: "x" } });
    const client = new AnthropicModelClient("k", "m", 1000, impl);
    await expect(client.complete({ system: "S", user: "U", schema: {} })).rejects.toThrow();
    expect(calls).toHaveLength(1);
  });
});
