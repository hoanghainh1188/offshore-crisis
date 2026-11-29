// Checks the model output strictly; anything unexpected is treated as bad output.
import { z } from "zod";
import { runChecks, type CheckContext } from "./prompt-checks.js";

export const MAX_LINE_CHARS = 300;
export const MAX_SENTENCES = 2;

/** Cheap, deterministic checks that also run in the prompt tests. Any failure means fallback. */
const RUNTIME_CHECKS = { max_sentences: MAX_SENTENCES, no_new_names: true, no_new_numbers: true } as const;

const ReplySchema = z.strictObject({
  line: z.string().trim().min(1).max(MAX_LINE_CHARS),
  revealed_fact_ids: z.array(z.string()),
});

export type NpcReply = z.infer<typeof ReplySchema>;

function sameIds(a: readonly string[], b: readonly string[]): boolean {
  const sa = new Set(a);
  return a.length === b.length && sa.size === a.length && b.every((id) => sa.has(id));
}

export function checkReply(output: string, ctx: CheckContext): NpcReply | null {
  let json: unknown;
  try {
    json = JSON.parse(output);
  } catch {
    return null;
  }
  const parsed = ReplySchema.safeParse(json);
  if (!parsed.success) return null;
  if (!sameIds(parsed.data.revealed_fact_ids, ctx.expectedReveal)) return null;
  return runChecks(RUNTIME_CHECKS, parsed.data, ctx).every((r) => r.pass) ? parsed.data : null;
}
