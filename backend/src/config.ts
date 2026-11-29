// All server settings come from environment variables (see .env.example).
export interface Config {
  readonly apiKey: string;
  readonly model: string;
  readonly promptVersion: string;
  readonly allowedOrigins: readonly string[];
  readonly modelTimeoutMs: number;
}

export const DEFAULT_MODEL = "claude-haiku-5-5";
export const DEFAULT_PROMPT_VERSION = "v1";
export const DEFAULT_MODEL_TIMEOUT_MS = 7000;

function positiveInt(value: string | undefined, fallback: number): number {
  const n = Number(value);
  return Number.isInteger(n) && n > 0 ? n : fallback;
}

export function readConfig(env: NodeJS.ProcessEnv = process.env): Config {
  return {
    apiKey: (env.ANTHROPIC_API_KEY ?? "").trim(),
    model: env.NPC_MODEL?.trim() || DEFAULT_MODEL,
    promptVersion: env.NPC_PROMPT_VERSION?.trim() || DEFAULT_PROMPT_VERSION,
    allowedOrigins: (env.ALLOWED_ORIGINS ?? "")
      .split(",")
      .map((o) => o.trim())
      .filter((o) => o.length > 0),
    modelTimeoutMs: positiveInt(env.MODEL_TIMEOUT_MS, DEFAULT_MODEL_TIMEOUT_MS),
  };
}
