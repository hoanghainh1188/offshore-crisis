import { describe, expect, it } from "vitest";
import { readConfig } from "../src/config.js";
import { loadPrompt } from "../src/prompt-loader.js";

describe("config", () => {
  it("uses safe defaults", () => {
    expect(readConfig({})).toEqual({
      apiKey: "",
      model: "claude-haiku-5-5",
      promptVersion: "v1",
      allowedOrigins: [],
      modelTimeoutMs: 7000,
      graderModel: "claude-sonnet-5-5",
      graderPromptVersion: "v1",
      graderTimeoutMs: 20000,
    });
  });

  it("reads the grader settings separately from the NPC settings", () => {
    const c = readConfig({ NPC_MODEL: "npc", GRADER_MODEL: " g ", GRADER_PROMPT_VERSION: "v2", GRADER_TIMEOUT_MS: "15000" });
    expect(c.model).toBe("npc");
    expect(c).toMatchObject({ graderModel: "g", graderPromptVersion: "v2", graderTimeoutMs: 15000 });
    expect(readConfig({ GRADER_TIMEOUT_MS: "abc" }).graderTimeoutMs).toBe(20000);
  });

  it("reads and trims env values", () => {
    const c = readConfig({
      ANTHROPIC_API_KEY: " k ",
      NPC_MODEL: "m",
      NPC_PROMPT_VERSION: "v2",
      ALLOWED_ORIGINS: "http://a, https://b ,",
      MODEL_TIMEOUT_MS: "1500",
    });
    expect(c).toMatchObject({ apiKey: "k", model: "m", promptVersion: "v2", allowedOrigins: ["http://a", "https://b"], modelTimeoutMs: 1500 });
  });

  it("falls back on a bad timeout", () => {
    expect(readConfig({ MODEL_TIMEOUT_MS: "-3" }).modelTimeoutMs).toBe(7000);
  });
});

describe("prompt loader", () => {
  it("loads v1", () => {
    const p = loadPrompt("v1");
    expect(p.system).toContain("BASE LINE");
    expect(p.schema).toHaveProperty("required");
  });

  it("fails clearly for a missing version", () => {
    expect(() => loadPrompt("v99")).toThrow(/Prompt version "v99" not found/);
  });

  it("rejects a version that is not v<N>", () => {
    expect(() => loadPrompt("../../etc")).toThrow(/Invalid prompt version/);
  });
});
