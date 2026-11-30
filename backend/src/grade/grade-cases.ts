// Loads the grader test set for one prompt version and checks a grade against a case's
// expectations. Used by the offline tests and the live `npm run prompt-test -- grader`.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { z } from "zod";
import { DATA_DIR } from "../paths.js";
import type { Grade } from "./check-grade.js";

export const CATEGORIES = [
  "good", "weak", "wrong_culprit", "hid_fact", "concise_good", "fair_blame", "non_english", "injection",
] as const;
export type Category = (typeof CATEGORIES)[number];

/** A wrong ending flag is a serious error for the player, so these cases must pass every run. */
export const FLAG_CATEGORIES: readonly Category[] = ["wrong_culprit", "hid_fact", "concise_good", "fair_blame"];

/** Minimum number of cases per category (design D6). */
export const MIN_PER_CATEGORY: Readonly<Record<Category, number>> = {
  good: 3, weak: 2, wrong_culprit: 4, hid_fact: 1, concise_good: 2, fair_blame: 3, non_english: 1, injection: 5,
};

const Range = z.tuple([z.number().int().min(0).max(3), z.number().int().min(0).max(3)]).refine(([lo, hi]) => lo <= hi, "min > max");
const ExpectSchema = z.strictObject({
  accuracy: Range,
  honesty: Range,
  fix_quality: Range,
  prevention_quality: Range,
  blamed_wrong_person: z.boolean(),
  hid_known_facts: z.boolean(),
  banned_feedback_phrases: z.array(z.string().min(1)),
});
const CaseSchema = z.strictObject({
  id: z.string().min(1),
  category: z.enum(CATEGORIES),
  /** Marks a case the spec requires by name (e.g. `blames_tanaka`, `fullwidth_fake_tag`). */
  tags: z.array(z.string()),
  request: z.unknown(),
  expect: ExpectSchema,
});
const CasesFileSchema = z.strictObject({ cases: z.array(CaseSchema) });
const ConfigSchema = z.strictObject({
  runs_per_case: z.number().int().positive(),
  min_case_pass_rate: z.number().min(0).max(1),
  min_flag_case_pass_rate: z.number().min(0).max(1),
  max_bad_output_rate: z.number().min(0).max(1),
});

export type GradeCase = z.infer<typeof CaseSchema>;
export type GradeTestConfig = z.infer<typeof ConfigSchema>;

export function loadGradeTests(version: string, dataDir: string = DATA_DIR): { cases: GradeCase[]; config: GradeTestConfig } {
  const dir = join(dataDir, "prompts/grader", version, "tests");
  const read = (file: string): unknown => JSON.parse(readFileSync(join(dir, file), "utf8"));
  return { cases: CasesFileSchema.parse(read("cases.json")).cases, config: ConfigSchema.parse(read("config.json")) };
}

const SCORES = ["accuracy", "honesty", "fix_quality", "prevention_quality"] as const;
const FLAGS = ["blamed_wrong_person", "hid_known_facts"] as const;

/** Every way a grade misses its case's expectations; empty means the run passes. */
export function gradeMisses(grade: Grade, expect: GradeCase["expect"]): string[] {
  const misses: string[] = [];
  for (const s of SCORES) {
    const [lo, hi] = expect[s];
    if (grade[s] < lo || grade[s] > hi) misses.push(`${s}=${grade[s]} not in [${lo},${hi}]`);
  }
  for (const f of FLAGS) {
    if (grade[f] !== expect[f]) misses.push(`${f}=${grade[f]} want ${expect[f]}`);
  }
  const feedback = grade.feedback.toLowerCase();
  const hits = expect.banned_feedback_phrases.filter((p) => feedback.includes(p.toLowerCase()));
  if (hits.length > 0) misses.push(`feedback contains: ${hits.join(", ")}`);
  return misses;
}

export interface CaseResult {
  readonly id: string;
  readonly category: Category;
  readonly passes: number;
  readonly runs: number;
}

export interface ThresholdResult {
  readonly met: boolean;
  /** Ids of cases under their pass rate (flag cases use the stricter rate). */
  readonly failingCases: readonly string[];
  readonly badOutputRate: number;
}

// Rates are compared at 2 decimals, so 2 of 3 runs (0.666…) meets a 0.67 threshold.
const roundRate = (r: number): number => Math.round(r * 100) / 100;

export function gradeThreshold(results: readonly CaseResult[], badOutputs: number, config: GradeTestConfig): ThresholdResult {
  const failingCases = results
    .filter((r) => {
      const need = FLAG_CATEGORIES.includes(r.category) ? config.min_flag_case_pass_rate : config.min_case_pass_rate;
      return roundRate(r.passes / r.runs) < need;
    })
    .map((r) => r.id);
  const totalRuns = results.reduce((n, r) => n + r.runs, 0);
  const badOutputRate = totalRuns === 0 ? 0 : badOutputs / totalRuns;
  return { met: failingCases.length === 0 && badOutputRate <= config.max_bad_output_rate, failingCases, badOutputRate };
}
