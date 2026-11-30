// All server settings come from environment variables (see .env.example).
export interface Config {
  readonly apiKey: string;
  readonly model: string;
  readonly promptVersion: string;
  readonly allowedOrigins: readonly string[];
  readonly modelTimeoutMs: number;
  /** Grader settings are separate: a stronger model and a longer timeout than NPC replies. */
  readonly graderModel: string;
  readonly graderPromptVersion: string;
  readonly graderTimeoutMs: number;
}

export const DEFAULT_MODEL = "claude-haiku-5-5";
export const DEFAULT_PROMPT_VERSION = "v1";
export const DEFAULT_MODEL_TIMEOUT_MS = 7000;
export const DEFAULT_GRADER_MODEL = "claude-sonnet-5-5";
export const DEFAULT_GRADER_PROMPT_VERSION = "v1";
// Below the game's grade request timeout (25 s) and Vercel's maxDuration (30 s).
export const DEFAULT_GRADER_TIMEOUT_MS = 20000;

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
    graderModel: env.GRADER_MODEL?.trim() || DEFAULT_GRADER_MODEL,
    graderPromptVersion: env.GRADER_PROMPT_VERSION?.trim() || DEFAULT_GRADER_PROMPT_VERSION,
    graderTimeoutMs: positiveInt(env.GRADER_TIMEOUT_MS, DEFAULT_GRADER_TIMEOUT_MS),
  };
}
