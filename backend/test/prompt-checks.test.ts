import { describe, expect, it } from "vitest";
import { bannedPhrases, countSentences, exactTags, maxSentences, noNewNames, noNewNumbers, runChecks } from "../src/prompt-checks.js";

const BASE = "We built exactly what the ticket said: 'grouped by calendar month'. Read OC-142 yourself.";
const NAMES = ["Linh", "Minh", "Trang", "Hana", "Tanaka-san"];

describe("countSentences / maxSentences", () => {
  it("counts plain sentences", () => {
    expect(countSentences(BASE)).toBe(2);
    expect(maxSentences(BASE, 2).pass).toBe(true);
    expect(maxSentences("One. Two. Three.", 2).pass).toBe(false);
  });

  it("treats ellipses and a leading '...' as no extra sentence", () => {
    expect(countSentences("...Fine. They asked in the shared chat.")).toBe(2);
    expect(countSentences("Um... I think so? Maybe.")).toBe(2);
  });

  it("counts a final clause without a full stop", () => {
    expect(countSentences("It was fine. Ask Trang")).toBe(2);
  });
});

describe("exactTags", () => {
  it("passes on the same ids in any order", () => {
    expect(exactTags(["a", "b"], ["b", "a"]).pass).toBe(true);
    expect(exactTags([], []).pass).toBe(true);
  });

  it("fails on extra, missing or duplicate ids", () => {
    expect(exactTags(["a", "x"], ["a"]).pass).toBe(false);
    expect(exactTags([], ["a"]).pass).toBe(false);
    expect(exactTags(["a", "a"], ["a"]).pass).toBe(false);
  });
});

describe("bannedPhrases", () => {
  it("is case-insensitive", () => {
    const r = bannedPhrases("It was the ROOT CAUSE, honestly.", ["root cause"]);
    expect(r.pass).toBe(false);
    expect(r.detail).toContain("root cause");
  });

  it("passes when none appear", () => {
    expect(bannedPhrases("We followed OC-142.", ["root cause", "translation"]).pass).toBe(true);
  });
});

describe("noNewNames", () => {
  it("passes when names come from the base line", () => {
    expect(noNewNames("Hana can tell you.", "Ask Hana about it.", NAMES).pass).toBe(true);
  });

  it("fails on a person the base line never names", () => {
    const r = noNewNames("Minh wrote that ticket.", BASE, NAMES);
    expect(r.pass).toBe(false);
    expect(r.detail).toContain("Minh");
  });

  it("matches whole words only", () => {
    expect(noNewNames("I'm in a minhute.", BASE, NAMES).pass).toBe(true);
  });

  it("treats Tanaka as Tanaka-san", () => {
    expect(noNewNames("Tanaka asked for it.", BASE, NAMES).pass).toBe(false);
    expect(noNewNames("Tanaka asked for it.", "Tanaka-san asked.", NAMES).pass).toBe(true);
  });
});

describe("noNewNumbers", () => {
  it("allows numbers from the base line", () => {
    expect(noNewNumbers("OC-142 is clear about it.", BASE).pass).toBe(true);
  });

  it("fails on a new date or number", () => {
    const r = noNewNumbers("We shipped on the 20th, see OC-142.", BASE);
    expect(r.pass).toBe(false);
    expect(r.detail).toContain("20");
  });
});

describe("runChecks", () => {
  it("runs every named check and reports failures by name", () => {
    const results = runChecks(
      { max_sentences: 2, exact_tags: true, banned_phrases: ["root cause"], no_new_names: true, no_new_numbers: true },
      { line: "Minh changed it on the 3rd.", revealed_fact_ids: [] },
      { baseLine: BASE, factText: null, expectedReveal: ["fact_lit_ticket_calendar"], names: NAMES },
    );
    const failed = results.filter((r) => !r.pass).map((r) => r.check);
    expect(failed.sort()).toEqual(["exact_tags", "no_new_names", "no_new_numbers"]);
  });
});
