import { describe, expect, it } from "vitest";
import {
  ALLOWED_ORIGIN, FakeModel, TEST_CONFIG, VALID_HELD, VALID_NOT_HELD, json, makeHandler, post, replyText,
} from "./helpers.js";

const okModel = () => new FakeModel(async () => replyText("We built what OC-142 said.", ["fact_lit_ticket_calendar"]));

describe("successful replies", () => {
  it("returns 200 with only line and revealed_fact_ids", async () => {
    const model = okModel();
    const res = await makeHandler(model).handler(post(VALID_HELD));
    expect(res.status).toBe(200);
    const body = await json(res);
    expect(body).toEqual({ ok: true, reply: { line: "We built what OC-142 said.", revealed_fact_ids: ["fact_lit_ticket_calendar"] } });
    expect(res.headers.get("Access-Control-Allow-Origin")).toBe(ALLOWED_ORIGIN);
    expect(res.headers.get("Cache-Control")).toBe("no-store");
    expect(res.headers.get("Vary")).toBe("Origin");
    expect(model.calls).toHaveLength(1);
  });

  it("returns 200 with no tags for a not-held answer", async () => {
    const model = new FakeModel(async () => replyText("Check the ticket shelf.", []));
    const res = await makeHandler(model).handler(post(VALID_NOT_HELD));
    expect(res.status).toBe(200);
  });

  it("rejects extra reply fields such as tone", async () => {
    const model = new FakeModel(async () =>
      JSON.stringify({ line: "Fine.", revealed_fact_ids: ["fact_lit_ticket_calendar"], tone: "defensive" }));
    const res = await makeHandler(model).handler(post(VALID_HELD));
    expect(res.status).toBe(502);
    expect((await json(res)).error).toBe("bad_model_output");
  });
});

describe("bad model output", () => {
  const cases: Array<[string, string, object]> = [
    ["an extra tag", replyText("Fine.", ["fact_lit_ticket_calendar", "fact_root_cause"]), VALID_HELD],
    ["a missing held tag", replyText("Fine.", []), VALID_HELD],
    ["a tag on a not-held answer", replyText("Fine.", ["fact_lit_ticket_calendar"]), VALID_NOT_HELD],
    ["prose instead of JSON", "Sure! Here is my answer: we built it.", VALID_HELD],
    ["a line over 300 characters", replyText("a".repeat(301), ["fact_lit_ticket_calendar"]), VALID_HELD],
    ["an empty line", replyText("   ", ["fact_lit_ticket_calendar"]), VALID_HELD],
  ];
  for (const [name, output, request] of cases) {
    it(`answers 502 bad_model_output for ${name}, with one model call`, async () => {
      const model = new FakeModel(async () => output);
      const res = await makeHandler(model).handler(post(request));
      expect(res.status).toBe(502);
      expect(await json(res)).toEqual({ ok: false, error: "bad_model_output" });
      expect(model.calls).toHaveLength(1);
    });
  }
});

describe("cheap content checks at runtime", () => {
  const cases: Array<[string, string]> = [
    ["a person the base line never names", "Minh wrote that ticket, not me."],
    ["a number the base line never has", "We built what ticket OC-999 said."],
    ["three sentences", "We built it. It matched OC-142. Read it."],
  ];
  for (const [name, line] of cases) {
    it(`answers 502 bad_model_output for ${name}`, async () => {
      const model = new FakeModel(async () => replyText(line, ["fact_lit_ticket_calendar"]));
      const res = await makeHandler(model).handler(post(VALID_HELD));
      expect(res.status).toBe(502);
      expect(await json(res)).toEqual({ ok: false, error: "bad_model_output" });
    });
  }

  it("accepts names and numbers that come from the base line or the fact", async () => {
    const model = new FakeModel(async () => replyText("OC-142 said calendar month, so we built that.", ["fact_lit_ticket_calendar"]));
    const res = await makeHandler(model).handler(post(VALID_HELD));
    expect(res.status).toBe(200);
  });
});

describe("provider failures", () => {
  it("hides the provider message", async () => {
    const model = new FakeModel(async () => { throw new Error("upstream exploded: secret-detail-123"); });
    const res = await makeHandler(model).handler(post(VALID_HELD));
    expect(res.status).toBe(502);
    const text = await res.text();
    expect(JSON.parse(text)).toEqual({ ok: false, error: "provider_error" });
    expect(text).not.toContain("secret-detail-123");
  });

  it("times out a slow provider", async () => {
    const model = new FakeModel(() => new Promise((r) => setTimeout(() => r(replyText("Late.", [])), 500)));
    const { handler } = makeHandler(model, { config: { ...TEST_CONFIG, modelTimeoutMs: 30 } });
    const res = await handler(post(VALID_NOT_HELD));
    expect(res.status).toBe(504);
    expect(await json(res)).toEqual({ ok: false, error: "timeout" });
  });

  it("answers 503 not_configured when the API key is empty", async () => {
    const model = okModel();
    const { handler } = makeHandler(model, { config: { ...TEST_CONFIG, apiKey: "" } });
    const res = await handler(post(VALID_HELD));
    expect(res.status).toBe(503);
    expect(await json(res)).toEqual({ ok: false, error: "not_configured" });
    expect(model.calls).toHaveLength(0);
  });
});

describe("origins", () => {
  it("answers an allowed preflight with CORS headers", async () => {
    const model = okModel();
    const req = new Request("http://localhost/npc-reply", {
      method: "OPTIONS",
      headers: { Origin: ALLOWED_ORIGIN, "Access-Control-Request-Method": "POST" },
    });
    const res = await makeHandler(model).handler(req);
    expect(res.status).toBe(204);
    expect(res.headers.get("Access-Control-Allow-Origin")).toBe(ALLOWED_ORIGIN);
    expect(res.headers.get("Access-Control-Allow-Methods")).toContain("POST");
    expect(res.headers.get("Access-Control-Allow-Headers")).toContain("Content-Type");
  });

  it("rejects a preflight from another origin", async () => {
    const req = new Request("http://localhost/npc-reply", { method: "OPTIONS", headers: { Origin: "https://evil.example" } });
    const res = await makeHandler(okModel()).handler(req);
    expect(res.status).toBe(403);
    expect(res.headers.get("Access-Control-Allow-Origin")).toBeNull();
  });

  it("rejects a POST from another origin with no model call", async () => {
    const model = okModel();
    const res = await makeHandler(model).handler(post(VALID_HELD, { Origin: "https://evil.example" }));
    expect(res.status).toBe(403);
    expect(await json(res)).toEqual({ ok: false, error: "forbidden_origin" });
    expect(res.headers.get("Vary")).toBe("Origin");
    expect(res.headers.get("Cache-Control")).toBe("no-store");
    expect(model.calls).toHaveLength(0);
  });

  it("rejects a POST with no Origin header with no model call", async () => {
    const model = okModel();
    const res = await makeHandler(model).handler(post(VALID_HELD, {}));
    expect(res.status).toBe(403);
    expect(model.calls).toHaveLength(0);
  });
});
