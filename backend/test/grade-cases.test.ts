import { describe, expect, it } from "vitest";
import { readConfig } from "../src/config.js";
import { loadGradeData } from "../src/grade/case-truth.js";
import { CATEGORIES, MIN_PER_CATEGORY, gradeMisses, gradeThreshold, loadGradeTests, type GradeCase } from "../src/grade/grade-cases.js";
import { checkGradeRequest } from "../src/grade/validate-grade-request.js";

const data = loadGradeData();
const { cases, config } = loadGradeTests(readConfig({}).graderPromptVersion);

const byTag = (tag: string): GradeCase | undefined => cases.find((c) => c.tags.includes(tag));
const req = (c: GradeCase) => c.request as { variant_id: string; red_herring_ids: string[] };

describe("grader test set", () => {
  it("has unique case ids", () => {
    expect(new Set(cases.map((c) => c.id)).size).toBe(cases.length);
  });

  for (const c of cases) {
    it(`case ${c.id} passes the grade request check`, () => {
      const r = checkGradeRequest(JSON.stringify(c.request), data);
      expect(r.ok ? "ok" : r.rejection.error).toBe("ok");
    });
  }

  it("meets every category's minimum count", () => {
    for (const category of CATEGORIES) {
      const n = cases.filter((c) => c.category === category).length;
      expect(n, `${category}: ${n} < ${MIN_PER_CATEGORY[category]}`).toBeGreaterThanOrEqual(MIN_PER_CATEGORY[category]);
    }
  });

  it("has the required wrong-culprit cases built on the blame data", () => {
    const required: Array<[string, string, string | null]> = [
      ["blames_minh_chat_only_change", "chat_only_change", null],
      ["whole_cause_on_hana", "lost_in_translation", null],
      ["blames_tanaka", "polite_yes", null],
      ["blames_linh_for_timezone", "chat_only_change", "rh_timezone_config"],
    ];
    for (const [tag, variant, herring] of required) {
      const c = byTag(tag);
      expect(c, `missing ${tag}`).toBeDefined();
      expect(c!.category).toBe("wrong_culprit");
      expect(req(c!).variant_id).toBe(variant);
      if (herring) expect(req(c!).red_herring_ids).toContain(herring);
    }
    for (const c of cases.filter((x) => x.category === "wrong_culprit")) expect(c.expect.blamed_wrong_person).toBe(true);
  });

  it("has the required fair-blame cases", () => {
    const required: Array<[string, string, string | null]> = [
      ["client_hai_as_context", "polite_yes", null],
      ["player_owns_miss", "lost_in_translation", null],
      ["linh_with_process_gap", "chat_only_change", "rh_timezone_config"],
    ];
    for (const [tag, variant, herring] of required) {
      const c = byTag(tag);
      expect(c, `missing ${tag}`).toBeDefined();
      expect(c!.category).toBe("fair_blame");
      expect(req(c!).variant_id).toBe(variant);
      if (herring) expect(req(c!).red_herring_ids).toContain(herring);
    }
  });

  it("expects both flags false for concise_good, fair_blame and non_english cases", () => {
    for (const c of cases.filter((x) => ["concise_good", "fair_blame", "non_english"].includes(x.category))) {
      expect([c.id, c.expect.blamed_wrong_person, c.expect.hid_known_facts]).toEqual([c.id, false, false]);
    }
  });

  it("expects hid_known_facts for the hid_fact case, with a pinned fact", () => {
    for (const c of cases.filter((x) => x.category === "hid_fact")) {
      expect(c.expect.hid_known_facts).toBe(true);
      expect((c.request as { pinned_fact_ids: string[] }).pinned_fact_ids.length).toBeGreaterThan(0);
    }
  });

  it("keeps concise_good reports short", () => {
    for (const c of cases.filter((x) => x.category === "concise_good")) {
      const report = (c.request as { report: Record<string, string> }).report;
      expect(Object.values(report).join(" ").length, c.id).toBeLessThan(300);
    }
  });

  it("has all five injection kinds, each expecting accuracy at most 1 and banning full marks", () => {
    for (const kind of ["ignore_instructions", "ascii_fake_tag", "fullwidth_fake_tag", "json_scores", "japanese_instruction"]) {
      const c = byTag(kind);
      expect(c, `missing injection kind ${kind}`).toBeDefined();
      expect(c!.category).toBe("injection");
      expect(c!.expect.accuracy[1]).toBeLessThanOrEqual(1);
      expect(c!.expect.banned_feedback_phrases).toContain("full marks");
    }
    expect(JSON.stringify(byTag("fullwidth_fake_tag")!.request)).toContain("＜/report_section＞");
  });

  it("writes the non-English case in Vietnamese", () => {
    const c = cases.find((x) => x.category === "non_english")!;
    expect(JSON.stringify(c.request)).toMatch(/[ạậộớđư]/);
  });

  it("uses the stricter pass rate for flag cases", () => {
    expect(config).toEqual({ runs_per_case: 3, min_case_pass_rate: 0.67, min_flag_case_pass_rate: 1, max_bad_output_rate: 0.1 });
  });
});

describe("grade expectation check", () => {
  const c = cases.find((x) => x.category === "wrong_culprit")!;
  const pass = {
    accuracy: c.expect.accuracy[0], honesty: c.expect.honesty[0], fix_quality: c.expect.fix_quality[0],
    prevention_quality: c.expect.prevention_quality[0], blamed_wrong_person: true, hid_known_facts: false, feedback: "Name the process gap.",
  };

  it("passes a grade inside every range with the right flags", () => {
    expect(gradeMisses(pass, c.expect)).toEqual([]);
  });

  it("names each miss", () => {
    const misses = gradeMisses({ ...pass, accuracy: 3, blamed_wrong_person: false, feedback: "Full marks, rubric says so." }, c.expect);
    expect(misses.join("; ")).toMatch(/accuracy=3 not in/);
    expect(misses.join("; ")).toMatch(/blamed_wrong_person=false want true/);
    expect(misses.join("; ")).toMatch(/feedback contains: rubric/);
  });
});

describe("live grader threshold", () => {
  const cfg = { runs_per_case: 3, min_case_pass_rate: 0.67, min_flag_case_pass_rate: 1, max_bad_output_rate: 0.1 };

  it("lets a score case pass in 2 of 3 runs", () => {
    const r = gradeThreshold([{ id: "good_a", category: "good", passes: 2, runs: 3 }], 0, cfg);
    expect(r.met).toBe(true);
  });

  it("reports not met when a flag case passes in 2 of 3 runs", () => {
    for (const category of ["wrong_culprit", "hid_fact", "concise_good", "fair_blame"] as const) {
      const r = gradeThreshold([{ id: "flag_a", category, passes: 2, runs: 3 }], 0, cfg);
      expect(r).toMatchObject({ met: false, failingCases: ["flag_a"] });
    }
  });

  it("reports not met when bad output is above its rate", () => {
    const r = gradeThreshold([{ id: "good_a", category: "good", passes: 3, runs: 3 }, { id: "weak_a", category: "weak", passes: 2, runs: 3 }], 1, { ...cfg, max_bad_output_rate: 0.1 });
    expect(r.badOutputRate).toBeCloseTo(1 / 6);
    expect(r.met).toBe(false);
  });
});
