// Which repo files the backend keeps a copy of in backend/data/.
// Vercel deploys backend/ as its root, so the function cannot read ../game at runtime.
import { readdirSync, statSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export const BACKEND_DIR = resolve(dirname(fileURLToPath(import.meta.url)), "..");
export const REPO_DIR = resolve(BACKEND_DIR, "..");
export const DATA_DIR = join(BACKEND_DIR, "data");

/** Source folders or files, relative to the repo root. Copies keep the same relative path. */
const SOURCES = [
  "game/dialogue/dialogue_offline.json",
  "game/case/templates",
  "game/report/report_form.json",
  "prompts/npc-reply",
  "prompts/grader",
] as const;

export interface SyncPair {
  /** Path relative to the repo root, also used under backend/data/. */
  readonly relPath: string;
  readonly source: string;
  readonly copy: string;
}

function walk(absPath: string): string[] {
  if (!statSync(absPath).isDirectory()) return [absPath];
  return readdirSync(absPath)
    .filter((name) => !name.startsWith("."))
    .flatMap((name) => walk(join(absPath, name)));
}

export function listSyncPairs(): SyncPair[] {
  return SOURCES.flatMap((src) => walk(join(REPO_DIR, src))).map((source) => {
    const relPath = relative(REPO_DIR, source);
    return { relPath, source, copy: join(DATA_DIR, relPath) };
  });
}

/** Every file currently under backend/data/, as repo-relative paths. */
export function listCopies(): string[] {
  try {
    return walk(DATA_DIR).map((p) => relative(DATA_DIR, p));
  } catch {
    return [];
  }
}
