// Loads the prompt test set (cases + live-run config) for one prompt version.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { z } from "zod";
import { DATA_DIR } from "./paths.js";
import { KNOWN_CHECKS } from "./prompt-checks.js";

const ChecksSchema = z.strictObject({
  max_sentences: z.number().int().positive().optional(),
  exact_tags: z.boolean().optional(),
  banned_phrases: z.array(z.string().min(1)).optional(),
  no_new_names: z.boolean().optional(),
  no_new_numbers: z.boolean().optional(),
});

const CaseSchema = z.strictObject({
  id: z.string().min(1),
  covers: z.array(z.string()),
  request: z.unknown(),
  checks: ChecksSchema,
});

const CasesFileSchema = z.strictObject({ cases: z.array(CaseSchema) });
const ConfigSchema = z.strictObject({
  runs_per_case: z.number().int().positive(),
  min_case_pass_rate: z.number().min(0).max(1),
});

export type PromptCase = z.infer<typeof CaseSchema>;
export type PromptTestConfig = z.infer<typeof ConfigSchema>;

// Keeps the schema and the check list in step at compile time.
const _allChecksCovered: Record<(typeof KNOWN_CHECKS)[number], true> = {
  max_sentences: true, exact_tags: true, banned_phrases: true, no_new_names: true, no_new_numbers: true,
};
void _allChecksCovered;

export function loadPromptTests(version: string, dataDir: string = DATA_DIR) {
  const dir = join(dataDir, "prompts/npc-reply", version, "tests");
  const read = (file: string) => JSON.parse(readFileSync(join(dir, file), "utf8")) as unknown;
  return {
    cases: CasesFileSchema.parse(read("cases.json")).cases,
    config: ConfigSchema.parse(read("config.json")),
  };
}
