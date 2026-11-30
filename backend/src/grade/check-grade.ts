// Checks the grader output strictly; anything unexpected is bad output (the game retries
// once, then falls back to keyword scoring).
import { z } from "zod";

export const MAX_FEEDBACK_CHARS = 600;

const Score = z.number().int().min(0).max(3);
const GradeSchema = z.strictObject({
  accuracy: Score,
  honesty: Score,
  fix_quality: Score,
  prevention_quality: Score,
  blamed_wrong_person: z.boolean(),
  hid_known_facts: z.boolean(),
  feedback: z.string().trim().min(1).max(MAX_FEEDBACK_CHARS),
});

export type Grade = z.infer<typeof GradeSchema>;

export function checkGrade(output: string): Grade | null {
  let json: unknown;
  try {
    json = JSON.parse(output);
  } catch {
    return null;
  }
  const parsed = GradeSchema.safeParse(json);
  return parsed.success ? parsed.data : null;
}
