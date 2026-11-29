import { describe, expect, it } from "vitest";
import { buildPrompt } from "../src/build-prompt.js";
import { loadGameData } from "../src/game-data.js";
import { loadPrompt } from "../src/prompt-loader.js";
import { resolveRequest } from "../src/validate-request.js";
import { FakeModel, TEST_CONFIG, VALID_HELD, makeHandler, post, replyText } from "./helpers.js";

describe("request log", () => {
  it("writes one line with status, error code and duration", async () => {
    const { handler, logs } = makeHandler(new FakeModel(async () => replyText("Fine.", ["fact_lit_ticket_calendar"])));
    await handler(post(VALID_HELD));
    expect(logs).toHaveLength(1);
    expect(logs[0]).toMatch(/^npc-reply method=POST status=200 error=- ms=\d+$/);
  });

  it("holds no API key, prompt text or request body on provider_error", async () => {
    const { handler, logs } = makeHandler(new FakeModel(async () => { throw new Error("boom"); }));
    await handler(post(VALID_HELD));
    expect(logs).toHaveLength(1);
    const line = logs[0]!;
    expect(line).toContain("status=502 error=provider_error");

    const data = loadGameData();
    const resolved = resolveRequest(VALID_HELD as never, data);
    if (!resolved.ok) throw new Error("fixture should resolve");
    const built = buildPrompt(resolved.value, loadPrompt("v1"));
    expect(line).not.toContain(TEST_CONFIG.apiKey);
    expect(line).not.toContain(built.baseLine);
    expect(line).not.toContain(built.system.slice(0, 40));
    expect(line).not.toContain(VALID_HELD.question_id);
    expect(line).not.toContain(VALID_HELD.fact_id);
    expect(line).not.toContain("boom");
  });

  it("logs the provider HTTP status and error class, not the message", async () => {
    const err = Object.assign(new Error("invalid x-api-key sk-secret-looking"), { status: 401, name: "AuthenticationError" });
    const { handler, logs } = makeHandler(new FakeModel(async () => { throw err; }));
    await handler(post(VALID_HELD));
    expect(logs[0]).toContain("provider_status=401 provider_error_class=AuthenticationError");
    expect(logs[0]).not.toContain("sk-secret-looking");
  });
});
