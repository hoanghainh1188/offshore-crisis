// Turns a raw /grade-report body into the run's resolved truth plus the report, or a
// rejection. No model call happens before this succeeds.
import { z } from "zod";
import { reject, type Result } from "../errors.js";
import type { CaseTruth, GradeData, RedHerring, TruthVariant } from "./case-truth.js";

// 4 sections × 600 code points × up to 4 UTF-8 bytes = 9.6 KB, plus ids.
export const MAX_GRADE_BODY_BYTES = 16 * 1024;
const MAX_IDS = 16;

const Id = z.string().min(1).max(64);
const IdList = z.array(Id).max(MAX_IDS);
const ReportSchema = z.strictObject({
  what_happened: z.string(),
  root_cause: z.string(),
  immediate_fix: z.string(),
  prevention: z.string(),
});
const GradeRequestSchema = z.strictObject({
  template_id: Id,
  variant_id: Id,
  red_herring_ids: IdList,
  revealed_fact_ids: IdList,
  pinned_fact_ids: IdList,
  report: ReportSchema,
});

export type Report = z.infer<typeof ReportSchema>;
export type SectionId = keyof Report;

export interface GradeRequest {
  readonly template: CaseTruth;
  readonly variant: TruthVariant;
  /** The red herrings drawn this run, in request order. */
  readonly redHerrings: readonly RedHerring[];
  readonly revealed: ReadonlySet<string>;
  readonly pinned: ReadonlySet<string>;
  readonly report: Report;
}

/** Godot counts String length in code points, so the limit does too (not UTF-16 units). */
const codePoints = (s: string): number => [...s].length;

const hasDuplicates = (ids: readonly string[]): boolean => new Set(ids).size !== ids.length;

function shapeCheck(text: string, data: GradeData): Result<z.infer<typeof GradeRequestSchema>> {
  if (Buffer.byteLength(text, "utf8") > MAX_GRADE_BODY_BYTES) return reject(413, "too_large");
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    return reject(400, "bad_json");
  }
  const parsed = GradeRequestSchema.safeParse(json);
  if (!parsed.success) return reject(400, "bad_request");
  const sections = Object.values(parsed.data.report);
  if (sections.every((s) => s.trim() === "")) return reject(400, "bad_request");
  if (sections.some((s) => codePoints(s) > data.maxCharsPerSection)) return reject(400, "bad_request");
  return { ok: true, value: parsed.data };
}

export function checkGradeRequest(text: string, data: GradeData): Result<GradeRequest> {
  const shaped = shapeCheck(text, data);
  if (!shaped.ok) return shaped;
  const raw = shaped.value;
  const unknown = reject(400, "unknown_id");

  const template = data.templates.get(raw.template_id);
  const variant = template?.variants.get(raw.variant_id);
  if (!template || !variant) return unknown;

  if (hasDuplicates(raw.red_herring_ids)) return unknown;
  const redHerrings: RedHerring[] = [];
  for (const id of raw.red_herring_ids) {
    const herring = template.redHerrings.get(id);
    if (!herring) return unknown;
    redHerrings.push(herring);
  }

  // A clue the player saw is a chain fact of this variant or a red herring drawn this run.
  const runFacts = new Set([...variant.chain.map((f) => f.id), ...raw.red_herring_ids]);
  if (hasDuplicates(raw.revealed_fact_ids) || hasDuplicates(raw.pinned_fact_ids)) return unknown;
  if (!raw.revealed_fact_ids.every((id) => runFacts.has(id))) return unknown;
  const revealed = new Set(raw.revealed_fact_ids);
  if (!raw.pinned_fact_ids.every((id) => revealed.has(id))) return unknown;

  return {
    ok: true,
    value: { template, variant, redHerrings, revealed, pinned: new Set(raw.pinned_fact_ids), report: raw.report },
  };
}
