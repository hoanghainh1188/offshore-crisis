import { fileURLToPath } from "node:url";

/** backend/data/, resolved from this file so it works locally and in the Vercel bundle. */
export const DATA_DIR = fileURLToPath(new URL("../data/", import.meta.url));
