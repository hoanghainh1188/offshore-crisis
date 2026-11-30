import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { DATA_DIR } from "./paths.js";

export interface PromptFiles {
  readonly version: string;
  readonly system: string;
  readonly schema: Record<string, unknown>;
}

/** Prompt folders under prompts/, one per endpoint. */
export type PromptName = "npc-reply" | "grader";

export function loadPrompt(version: string, dataDir: string = DATA_DIR, name: PromptName = "npc-reply"): PromptFiles {
  // The version only ever names a folder; reject anything that could walk the file tree.
  if (!/^v\d+$/.test(version)) throw new Error(`Invalid prompt version "${version}" (expected v<N>).`);
  const dir = join(dataDir, "prompts", name, version);
  if (!existsSync(dir)) throw new Error(`Prompt version "${version}" not found in data/prompts/${name}/.`);
  return {
    version,
    system: readFileSync(join(dir, "system.md"), "utf8").trim(),
    schema: JSON.parse(readFileSync(join(dir, "schema.json"), "utf8")) as Record<string, unknown>,
  };
}
