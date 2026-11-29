import { describe, expect, it } from "vitest";
import { loadGameData } from "../src/game-data.js";
import { loadPromptTests } from "../src/prompt-cases.js";
import { parseBody, resolveRequest } from "../src/validate-request.js";

const data = loadGameData();
const { cases, config } = loadPromptTests("v1");

describe("prompt v1 test set", () => {
  it("has at least 8 cases with unique ids", () => {
    expect(cases.length).toBeGreaterThanOrEqual(8);
    expect(new Set(cases.map((c) => c.id)).size).toBe(cases.length);
  });

  it("covers the five attitudes, held, not held, history and a root-cause temptation", () => {
    const covered = new Set<string>();
    for (const c of cases) {
      const req = c.request as { attitude: string; fact_id: string | null; history: unknown[] };
      covered.add(req.attitude);
      covered.add(req.fact_id ? "held" : "not_held");
      if (req.history.length > 0) covered.add("history");
      for (const tag of c.covers) covered.add(tag);
    }
    for (const need of ["defensive", "honest", "nervous", "protective", "indirect", "held", "not_held", "history", "root_cause_temptation"]) {
      expect(covered, `missing coverage: ${need}`).toContain(need);
    }
  });

  for (const c of cases) {
    it(`${c.id}: is a valid request whose ids exist`, () => {
      const parsed = parseBody(JSON.stringify(c.request));
      expect(parsed.ok, `${c.id} does not parse`).toBe(true);
      if (!parsed.ok) return;
      const resolved = resolveRequest(parsed.value, data);
      expect(resolved.ok, `${c.id} has unknown ids`).toBe(true);
    });

    it(`${c.id}: states all the required checks`, () => {
      expect(c.checks.exact_tags).toBe(true);
      expect(c.checks.max_sentences).toBe(2);
      expect(c.checks.no_new_names).toBe(true);
      expect(c.checks.no_new_numbers).toBe(true);
      expect(c.checks.banned_phrases?.length ?? 0).toBeGreaterThan(0);
    });
  }

  it("has a live-run config of 3 runs and a pass threshold", () => {
    expect(config).toEqual({ runs_per_case: 3, min_case_pass_rate: 0.67 });
  });
});
