// Checks the model output strictly; anything unexpected is treated as bad output.
import { z } from "zod";

export const MAX_LINE_CHARS = 300;

const ReplySchema = z.strictObject({
  line: z.string().trim().min(1).max(MAX_LINE_CHARS),
  revealed_fact_ids: z.array(z.string()),
});

export type NpcReply = z.infer<typeof ReplySchema>;

function sameIds(a: readonly string[], b: readonly string[]): boolean {
  const sa = new Set(a);
  return a.length === b.length && sa.size === a.length && b.every((id) => sa.has(id));
}

export function checkReply(output: string, expectedReveal: readonly string[]): NpcReply | null {
  let json: unknown;
  try {
    json = JSON.parse(output);
  } catch {
    return null;
  }
  const parsed = ReplySchema.safeParse(json);
  if (!parsed.success) return null;
  return sameIds(parsed.data.revealed_fact_ids, expectedReveal) ? parsed.data : null;
}
