// Copies game data and prompt files into backend/data/ (see sync-manifest.ts).
import { copyFileSync, mkdirSync, rmSync } from "node:fs";
import { dirname } from "node:path";
import { DATA_DIR, listSyncPairs } from "./sync-manifest.js";

rmSync(DATA_DIR, { recursive: true, force: true });
const pairs = listSyncPairs();
for (const pair of pairs) {
  mkdirSync(dirname(pair.copy), { recursive: true });
  copyFileSync(pair.source, pair.copy);
}
console.log(`Synced ${pairs.length} files into backend/data/.`);
