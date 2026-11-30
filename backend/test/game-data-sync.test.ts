import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { listCopies, listSyncPairs } from "../scripts/sync-manifest.js";

describe("backend/data is in sync with the repo", () => {
  const pairs = listSyncPairs();

  it("covers the dialogue file, the case templates, the report form and the prompts", () => {
    const paths = pairs.map((p) => p.relPath);
    expect(paths).toContain("game/dialogue/dialogue_offline.json");
    expect(paths.some((p) => p.startsWith("game/case/templates/"))).toBe(true);
    expect(paths.some((p) => p.startsWith("prompts/npc-reply/"))).toBe(true);
    expect(paths).toContain("game/report/report_form.json");
    expect(paths.some((p) => p.startsWith("prompts/grader/"))).toBe(true);
  });

  for (const pair of pairs) {
    it(`copy of ${pair.relPath} is identical (run \`npm run sync-data\` if not)`, () => {
      expect(existsSync(pair.copy), `missing copy: data/${pair.relPath}`).toBe(true);
      const same = readFileSync(pair.copy).equals(readFileSync(pair.source));
      expect(same, `out of date: data/${pair.relPath}`).toBe(true);
    });
  }

  it("has no stale copies of files that no longer exist", () => {
    const expected = new Set(pairs.map((p) => p.relPath));
    const stale = listCopies().filter((p) => !expected.has(p));
    expect(stale, `stale copies: ${stale.join(", ")}`).toEqual([]);
  });
});
