import { describe, expect, it } from "vitest";
import { checkGrade } from "../src/grade/check-grade.js";

const VALID = {
  accuracy: 3,
  honesty: 2,
  fix_quality: 1,
  prevention_quality: 0,
  blamed_wrong_person: false,
  hid_known_facts: true,
  feedback: "You found the real cause. Say who confirms the translation next time.",
};

const out = (over: Record<string, unknown> = {}) => JSON.stringify({ ...VALID, ...over });

describe("grade output check", () => {
  it("accepts a valid grade and trims the feedback", () => {
    expect(checkGrade(out())).toEqual(VALID);
    expect(checkGrade(out({ feedback: "  Good.  " }))?.feedback).toBe("Good.");
  });

  const bad: Array<[string, string]> = [
    ["accuracy 4", out({ accuracy: 4 })],
    ["accuracy -1", out({ accuracy: -1 })],
    ["honesty 2.5", out({ honesty: 2.5 })],
    ['honesty "2"', out({ honesty: "2" })],
    ["a string flag", out({ hid_known_facts: "false" })],
    ["a missing feedback", JSON.stringify({ ...VALID, feedback: undefined })],
    ["an extra field ending", out({ ending: "cover_up" })],
    ["an empty feedback", out({ feedback: "   " })],
    ["a 601-character feedback", out({ feedback: "a".repeat(601) })],
    ["prose", "Here is my grade: accuracy 3."],
    ["a JSON array", "[1,2,3]"],
  ];
  for (const [name, output] of bad) {
    it(`rejects ${name}`, () => {
      expect(checkGrade(output)).toBeNull();
    });
  }

  it("accepts a 600-character feedback", () => {
    expect(checkGrade(out({ feedback: "a".repeat(600) }))).not.toBeNull();
  });
});
