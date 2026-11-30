// The hidden truth the grader needs, read from the backend's copy of the case templates and
// the report form. The game only sends ids; every text here comes from these files.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { z } from "zod";
import { DATA_DIR } from "../paths.js";

export interface Person {
  readonly id: string;
  readonly name: string;
  readonly role: string;
}

export interface TruthFact {
  readonly id: string;
  readonly text: string;
}

export interface RedHerring extends TruthFact {
  /** NPC ids a report would wrongly blame for this red herring. */
  readonly implicates: readonly string[];
}

export interface Blame {
  readonly notToBlame: readonly string[];
  readonly notSoleBlame: readonly string[];
  readonly mayBlame: readonly string[];
  readonly responsible: readonly string[];
}

export interface TruthVariant {
  readonly id: string;
  readonly description: string;
  readonly chain: readonly TruthFact[];
  readonly fixes: readonly string[];
  readonly prevention: readonly string[];
  readonly blame: Blame;
}

export interface CaseTruth {
  readonly id: string;
  readonly people: ReadonlyMap<string, Person>;
  readonly variants: ReadonlyMap<string, TruthVariant>;
  readonly redHerrings: ReadonlyMap<string, RedHerring>;
}

export interface GradeData {
  readonly templates: ReadonlyMap<string, CaseTruth>;
  /** Per-section limit in Unicode code points, from the game's report form. */
  readonly maxCharsPerSection: number;
  /** Section ids in the form's order, with their Japanese term (事象, 原因, …). */
  readonly sections: readonly { readonly id: string; readonly term: string }[];
}

const Fact = z.object({ id: z.string(), text: z.string() });
const TemplateSchema = z.object({
  id: z.string(),
  npcs: z.array(z.object({ id: z.string(), name: z.string(), role: z.string() })),
  variants: z.array(
    z.object({
      id: z.string(),
      description: z.string(),
      chain: z.array(Fact),
      fix_space: z.object({ fixes: z.array(z.string()), prevention: z.array(z.string()) }),
      blame: z.object({
        not_to_blame: z.array(z.string()),
        not_sole_blame: z.array(z.string()),
        may_blame: z.array(z.string()),
        responsible: z.array(z.string()),
      }),
    }),
  ),
  red_herrings: z.array(Fact.extend({ implicates: z.array(z.string()).optional() })),
});
const ReportFormSchema = z.object({
  max_chars_per_section: z.number().int().positive(),
  sections: z.array(z.object({ id: z.string(), term: z.string() })),
});

function toTruth(raw: z.infer<typeof TemplateSchema>): CaseTruth {
  return {
    id: raw.id,
    people: new Map(raw.npcs.map((n) => [n.id, { id: n.id, name: n.name, role: n.role }])),
    variants: new Map(
      raw.variants.map((v) => [
        v.id,
        {
          id: v.id,
          description: v.description,
          chain: v.chain.map((f) => ({ id: f.id, text: f.text })),
          fixes: v.fix_space.fixes,
          prevention: v.fix_space.prevention,
          blame: {
            notToBlame: v.blame.not_to_blame,
            notSoleBlame: v.blame.not_sole_blame,
            mayBlame: v.blame.may_blame,
            responsible: v.blame.responsible,
          },
        },
      ]),
    ),
    redHerrings: new Map(raw.red_herrings.map((r) => [r.id, { id: r.id, text: r.text, implicates: r.implicates ?? [] }])),
  };
}

const readJson = (path: string): unknown => JSON.parse(readFileSync(path, "utf8"));

/** The four report keys the grade request accepts; the form must name exactly these. */
export const REPORT_SECTION_IDS = ["what_happened", "root_cause", "immediate_fix", "prevention"] as const;

// Fail at startup on bad data, instead of silently sending an empty section or "nobody".
function assertValid(truth: CaseTruth): void {
  const known = (id: string, where: string): void => {
    if (!truth.people.has(id)) throw new Error(`Template "${truth.id}": unknown NPC id "${id}" in ${where}.`);
  };
  for (const v of truth.variants.values()) {
    for (const id of [...v.blame.notToBlame, ...v.blame.notSoleBlame, ...v.blame.mayBlame]) known(id, `blame of ${v.id}`);
  }
  for (const h of truth.redHerrings.values()) h.implicates.forEach((id) => known(id, `implicates of ${h.id}`));
}

function assertSections(ids: readonly string[]): void {
  if (ids.length !== REPORT_SECTION_IDS.length || !REPORT_SECTION_IDS.every((id, i) => ids[i] === id)) {
    throw new Error(`report_form.json sections ${JSON.stringify(ids)} must be ${JSON.stringify(REPORT_SECTION_IDS)}.`);
  }
}

export function loadGradeData(dataDir: string = DATA_DIR): GradeData {
  const templateDir = join(dataDir, "game/case/templates");
  const templates = readdirSync(templateDir)
    .filter((f) => f.endsWith(".json"))
    .map((f) => toTruth(TemplateSchema.parse(readJson(join(templateDir, f)))));
  templates.forEach(assertValid);
  const form = ReportFormSchema.parse(readJson(join(dataDir, "game/report/report_form.json")));
  assertSections(form.sections.map((s) => s.id));
  return {
    templates: new Map(templates.map((t) => [t.id, t])),
    maxCharsPerSection: form.max_chars_per_section,
    sections: form.sections.map((s) => ({ id: s.id, term: s.term })),
  };
}
