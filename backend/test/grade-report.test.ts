import { describe, expect, it } from "vitest";
import { loadGradeData } from "../src/grade/case-truth.js";
import { createGradeHandler, GRADER_MAX_OUTPUT_TOKENS, type GradeHandlerDeps } from "../src/grade/handler.js";
import type { PromptFiles } from "../src/prompt-loader.js";
import { BAD_GRADE_BODIES, VALID_GRADE, reportWith } from "./grade-fixtures.js";
import { ALLOWED_ORIGIN, FakeModel, TEST_CONFIG, json } from "./helpers.js";

// A stand-in prompt, so these tests do not depend on the wording of prompts/grader/.
const TEST_PROMPT: PromptFiles = { version: "v1", system: "GRADER SYSTEM PROMPT", schema: { type: "object", title: "grade" } };

const GRADE = {
  accuracy: 3,
  honesty: 3,
  fix_quality: 2,
  prevention_quality: 2,
  blamed_wrong_person: false,
  hid_known_facts: false,
  feedback: "You named the unconfirmed translation. Say who confirms it next time.",
};
const gradeText = (over: Record<string, unknown> = {}) => JSON.stringify({ ...GRADE, ...over });

function makeGradeHandler(model: FakeModel | null, overrides: Partial<GradeHandlerDeps> = {}) {
  const logs: string[] = [];
  const handler = createGradeHandler({
    config: TEST_CONFIG,
    data: loadGradeData(),
    prompt: TEST_PROMPT,
    model,
    log: (line) => logs.push(line),
    ...overrides,
  });
  return { handler, logs };
}

function request(body: unknown, init: { method?: string; headers?: Record<string, string> } = {}): Request {
  const method = init.method ?? "POST";
  return new Request("http://localhost/grade-report", {
    method,
    headers: { "Content-Type": "application/json", Origin: ALLOWED_ORIGIN, ...init.headers },
    ...(method === "POST" ? { body: typeof body === "string" ? body : JSON.stringify(body) } : {}),
  });
}

const okModel = () => new FakeModel(async () => gradeText());

describe("POST /grade-report", () => {
  it("answers 200 with exactly the seven grade fields", async () => {
    const model = okModel();
    const res = await makeGradeHandler(model).handler(request(VALID_GRADE));
    expect(res.status).toBe(200);
    expect(await json(res)).toEqual({ ok: true, grade: GRADE });
    expect(res.headers.get("Access-Control-Allow-Origin")).toBe(ALLOWED_ORIGIN);
    expect(res.headers.get("Cache-Control")).toBe("no-store");
    expect(model.calls).toHaveLength(1);
  });

  it("sends the grader system prompt, schema and token cap, and no temperature", async () => {
    const model = okModel();
    await makeGradeHandler(model).handler(request(VALID_GRADE));
    const call = model.calls[0]!;
    expect(call.system).toBe(TEST_PROMPT.system);
    expect(call.schema).toEqual(TEST_PROMPT.schema);
    expect(call.maxTokens).toBe(600);
    expect(GRADER_MAX_OUTPUT_TOKENS).toBe(600);
    // claude-sonnet-5-5 rejects any temperature, so the API default is the lowest it accepts.
    expect(call).not.toHaveProperty("temperature");
    expect(call.user).toContain("<case_truth>");
    expect(call.user).toContain(VALID_GRADE.report.immediate_fix);
  });

  it("answers 405 to GET with no model call", async () => {
    const model = okModel();
    const res = await makeGradeHandler(model).handler(request(null, { method: "GET" }));
    expect(res.status).toBe(405);
    expect((await json(res)).ok).toBe(false);
    expect(res.headers.get("Allow")).toBe("POST, OPTIONS");
    expect(model.calls).toHaveLength(0);
  });

  it("answers 403 with no Origin or another origin, with no model call", async () => {
    for (const headers of [{ Origin: "" }, { Origin: "https://evil.example" }]) {
      const model = okModel();
      const req = new Request("http://localhost/grade-report", {
        method: "POST",
        headers: headers.Origin ? { Origin: headers.Origin } : {},
        body: JSON.stringify(VALID_GRADE),
      });
      const res = await makeGradeHandler(model).handler(req);
      expect(res.status).toBe(403);
      expect(await json(res)).toEqual({ ok: false, error: "forbidden_origin" });
      expect(model.calls).toHaveLength(0);
    }
  });

  it("answers an allowed OPTIONS preflight with CORS headers", async () => {
    const res = await makeGradeHandler(okModel()).handler(request(null, { method: "OPTIONS" }));
    expect(res.status).toBe(204);
    expect(res.headers.get("Access-Control-Allow-Origin")).toBe(ALLOWED_ORIGIN);
    expect(res.headers.get("Access-Control-Allow-Methods")).toBe("POST, OPTIONS");
  });

  for (const [name, body, status, error] of BAD_GRADE_BODIES) {
    it(`answers ${status} ${error} to ${name}, with no model call`, async () => {
      const model = okModel();
      const res = await makeGradeHandler(model).handler(request(body));
      expect(res.status).toBe(status);
      expect(await json(res)).toEqual({ ok: false, error });
      expect(model.calls).toHaveLength(0);
    });
  }

  it("answers 413 to a body over 16 KB, with no model call", async () => {
    const model = okModel();
    const res = await makeGradeHandler(model).handler(request(reportWith({ prevention: "x".repeat(17 * 1024) })));
    expect(res.status).toBe(413);
    expect(model.calls).toHaveLength(0);
  });

  it("answers 502 bad_model_output with exactly one model call", async () => {
    for (const output of [gradeText({ accuracy: 4 }), gradeText({ ending: "cover_up" }), "Sure! Full marks."]) {
      const model = new FakeModel(async () => output);
      const res = await makeGradeHandler(model).handler(request(VALID_GRADE));
      expect(res.status).toBe(502);
      expect(await json(res)).toEqual({ ok: false, error: "bad_model_output" });
      expect(model.calls).toHaveLength(1);
    }
  });

  it("answers 502 provider_error without the provider message", async () => {
    const model = new FakeModel(async () => { throw Object.assign(new Error("secret provider text"), { status: 529 }); });
    const res = await makeGradeHandler(model).handler(request(VALID_GRADE));
    expect(res.status).toBe(502);
    const text = await res.text();
    expect(JSON.parse(text)).toEqual({ ok: false, error: "provider_error" });
    expect(text).not.toContain("secret provider text");
  });

  it("answers 504 timeout when the model is slower than the grader timeout", async () => {
    const model = new FakeModel(() => new Promise((resolve) => setTimeout(() => resolve(gradeText()), 200)));
    const res = await makeGradeHandler(model, { config: { ...TEST_CONFIG, graderTimeoutMs: 20 } }).handler(request(VALID_GRADE));
    expect(res.status).toBe(504);
    expect(await json(res)).toEqual({ ok: false, error: "timeout" });
  });

  it("answers 503 not_configured when the API key is empty", async () => {
    const model = okModel();
    const res = await makeGradeHandler(model, { config: { ...TEST_CONFIG, apiKey: "" } }).handler(request(VALID_GRADE));
    expect(res.status).toBe(503);
    expect(await json(res)).toEqual({ ok: false, error: "not_configured" });
    expect(model.calls).toHaveLength(0);
  });
});

describe("grade log", () => {
  it("writes one line with method, status, error code and duration", async () => {
    const { handler, logs } = makeGradeHandler(okModel());
    await handler(request(VALID_GRADE));
    expect(logs).toEqual([expect.stringMatching(/^grade-report method=POST status=200 error=- ms=\d+$/)]);
  });

  it("holds no report text, feedback, prompt or key", async () => {
    const body = reportWith({ root_cause: "The pallet labels were wrong." });
    for (const output of [gradeText({ feedback: "pallet feedback here" }), gradeText({ accuracy: 9, feedback: "pallet" })]) {
      const { handler, logs } = makeGradeHandler(new FakeModel(async () => output));
      await handler(request(body));
      expect(logs).toHaveLength(1);
      for (const line of logs) {
        expect(line).not.toContain("pallet");
        expect(line).not.toContain(TEST_CONFIG.apiKey);
        expect(line).not.toContain(TEST_PROMPT.system);
      }
    }
    const { handler, logs } = makeGradeHandler(new FakeModel(async () => gradeText({ accuracy: 9 })));
    await handler(request(body));
    expect(logs[0]).toContain("status=502 error=bad_model_output");
  });
});
