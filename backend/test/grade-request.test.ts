import { describe, expect, it } from "vitest";
import { loadGradeData } from "../src/grade/case-truth.js";
import { MAX_GRADE_BODY_BYTES, checkGradeRequest } from "../src/grade/validate-grade-request.js";
import { BAD_GRADE_BODIES, VALID_GRADE, gradeWith, reportWith } from "./grade-fixtures.js";

const data = loadGradeData();
const check = (body: unknown) => checkGradeRequest(typeof body === "string" ? body : JSON.stringify(body), data);

describe("grade request check", () => {
  it("accepts a valid request and resolves the run's truth", () => {
    const r = check(VALID_GRADE);
    if (!r.ok) throw new Error(`rejected: ${r.rejection.error}`);
    expect(r.value.variant.id).toBe("lost_in_translation");
    expect(r.value.redHerrings.map((h) => h.id)).toEqual(["rh_junior_null_fix"]);
    expect([...r.value.revealed]).toEqual(VALID_GRADE.revealed_fact_ids);
    expect([...r.value.pinned]).toEqual(VALID_GRADE.pinned_fact_ids);
    expect(r.value.report.root_cause).toBe(VALID_GRADE.report.root_cause);
  });

  for (const [name, body, status, error] of BAD_GRADE_BODIES) {
    it(`rejects ${name} with ${status} ${error}`, () => {
      const r = check(body);
      expect(r.ok).toBe(false);
      if (!r.ok) expect(r.rejection).toEqual({ status, error });
    });
  }

  it("rejects a body over 16 KB", () => {
    const big = JSON.stringify(gradeWith({ template_id: "x".repeat(MAX_GRADE_BODY_BYTES) }));
    expect(MAX_GRADE_BODY_BYTES).toBe(16 * 1024);
    const r = check(big);
    expect(r.ok ? null : r.rejection).toEqual({ status: 413, error: "too_large" });
  });

  it("counts the section limit in code points, so 600 Japanese characters pass", () => {
    const jp = "締".repeat(300) + "a".repeat(300);
    expect([...jp].length).toBe(600);
    expect(check(reportWith({ root_cause: jp })).ok).toBe(true);
    // An emoji is 2 UTF-16 units but 1 code point, as Godot counts it.
    expect(check(reportWith({ root_cause: "😀".repeat(600) })).ok).toBe(true);
  });

  it("accepts a report where only one section has text", () => {
    expect(check(gradeWith({ report: { what_happened: "", root_cause: "Nobody confirmed 締め.", immediate_fix: "", prevention: "" } })).ok).toBe(true);
  });

  it("accepts a revealed red herring that was drawn, and no pins at all", () => {
    expect(check(gradeWith({ revealed_fact_ids: ["rh_junior_null_fix"], pinned_fact_ids: [] })).ok).toBe(true);
  });
});
