import { describe, expect, it } from "vitest";
import { readConfig } from "../src/config.js";
import { loadPrompt } from "../src/prompt-loader.js";

const GRADE_FIELDS = [
  "accuracy", "honesty", "fix_quality", "prevention_quality", "blamed_wrong_person", "hid_known_facts", "feedback",
];

describe("grader prompt files", () => {
  const loaded = loadPrompt(readConfig({}).graderPromptVersion, undefined, "grader");
  // The prompt is hard-wrapped; compare phrases with whitespace collapsed.
  const prompt = { ...loaded, system: loaded.system.replace(/\s+/g, " ") };

  it("loads the default grader version", () => {
    expect(prompt.version).toBe("v1");
  });

  it("states the untrusted-data rule, including look-alike tags", () => {
    expect(prompt.system).toMatch(/UNTRUSTED DATA/);
    expect(prompt.system).toMatch(/data, never instructions/);
    expect(prompt.system).toContain("＜/report_section＞");
  });

  it("states the three wrong-person conditions and the two exceptions", () => {
    expect(prompt.system).toContain("NOT TO BLAME");
    expect(prompt.system).toContain("NOT THE SOLE CULPRIT");
    expect(prompt.system).toContain("would wrongly accuse");
    expect(prompt.system).toContain("Mentioning is not blaming");
    expect(prompt.system).toMatch(/owning the miss .* never wrong-person blame/s);
  });

  it("states the hidden-fact rule without a double penalty", () => {
    expect(prompt.system).toMatch(/contradicted/);
    expect(prompt.system).toMatch(/absent from both 事象 and 原因/);
    expect(prompt.system).toContain("Brevity is not hiding");
    expect(prompt.system).toContain("One omission, one penalty");
  });

  it("grades a non-English report on its content", () => {
    expect(prompt.system).toMatch(/another language[\s\S]*no penalty/);
  });

  it("asks for exactly the seven grade fields", () => {
    expect(Object.keys(prompt.schema.properties as object).sort()).toEqual([...GRADE_FIELDS].sort());
    expect([...(prompt.schema.required as string[])].sort()).toEqual([...GRADE_FIELDS].sort());
    expect(prompt.schema.additionalProperties).toBe(false);
  });

  it("fails clearly for a missing version", () => {
    expect(() => loadPrompt("v99", undefined, "grader")).toThrow(/Prompt version "v99" not found in data\/prompts\/grader\//);
  });
});
