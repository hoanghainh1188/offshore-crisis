import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { afterEach, describe, expect, it } from "vitest";
import { loadGradeData } from "../src/grade/case-truth.js";
import { DATA_DIR } from "../src/paths.js";

const dirs: string[] = [];
afterEach(() => dirs.splice(0).forEach((d) => rmSync(d, { recursive: true, force: true })));

/** A copy of backend/data with one JSON file changed. */
function dataWith(relPath: string, change: (json: Record<string, any>) => void): string {
  const dir = mkdtempSync(join(tmpdir(), "grade-data-"));
  dirs.push(dir);
  cpSync(DATA_DIR, dir, { recursive: true });
  const file = join(dir, relPath);
  const json = JSON.parse(readFileSync(file, "utf8")) as Record<string, any>;
  change(json);
  writeFileSync(file, JSON.stringify(json));
  return dir;
}

describe("grade data load checks", () => {
  it("loads the shipped data", () => {
    expect(loadGradeData().sections.map((s) => s.id)).toEqual(["what_happened", "root_cause", "immediate_fix", "prevention"]);
  });

  it("fails when the report form renames a section", () => {
    const dir = dataWith("game/report/report_form.json", (j) => { j.sections[1].id = "cause"; });
    expect(() => loadGradeData(dir)).toThrow(/report_form.json sections/);
  });

  it("fails on an unknown NPC id in blame data or implicates", () => {
    const blame = dataWith("game/case/templates/wrong_delivery.json", (j) => { j.variants[0].blame.not_to_blame.push("mihn"); });
    expect(() => loadGradeData(blame)).toThrow(/unknown NPC id "mihn"/);
    const herring = dataWith("game/case/templates/wrong_delivery.json", (j) => { j.red_herrings[0].implicates = ["nobody_here"]; });
    expect(() => loadGradeData(herring)).toThrow(/unknown NPC id "nobody_here" in implicates/);
  });
});
