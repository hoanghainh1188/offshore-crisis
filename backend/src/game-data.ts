// Read-only view of the game data copied into backend/data/ by `npm run sync-data`.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { z } from "zod";
import { DATA_DIR } from "./paths.js";

export interface Npc {
  readonly id: string;
  readonly name: string;
  readonly role: string;
  readonly attitudes: readonly string[];
}

export interface Fact {
  readonly id: string;
  readonly text: string;
}

export interface Variant {
  readonly id: string;
  readonly description: string;
}

export interface Question {
  readonly id: string;
  readonly text: string;
  readonly fact: string | null;
  readonly holds: Readonly<Record<string, string>>;
  readonly notHeld: Readonly<Record<string, string>>;
}

export interface Template {
  readonly id: string;
  readonly npcs: ReadonlyMap<string, Npc>;
  readonly facts: ReadonlyMap<string, Fact>;
  readonly variants: readonly Variant[];
}

export interface GameData {
  readonly templates: ReadonlyMap<string, Template>;
  /** npc id → question id → question. Dialogue is shared across templates. */
  readonly questionsByNpc: ReadonlyMap<string, ReadonlyMap<string, Question>>;
}

const FactSchema = z.object({ id: z.string(), text: z.string() });
const TemplateSchema = z.object({
  id: z.string(),
  npcs: z.array(z.object({ id: z.string(), name: z.string(), role: z.string(), attitudes: z.array(z.string()) })),
  variants: z.array(z.object({ id: z.string(), description: z.string(), chain: z.array(FactSchema) })),
  red_herrings: z.array(FactSchema),
});
const LinesSchema = z.record(z.string(), z.string());
const DialogueSchema = z.object({
  npcs: z.record(
    z.string(),
    z.object({
      questions: z.array(
        z.object({
          id: z.string(),
          text: z.string(),
          fact: z.string().optional(),
          holds: LinesSchema.optional(),
          not_held: LinesSchema,
        }),
      ),
    }),
  ),
});

function readJson(path: string): unknown {
  return JSON.parse(readFileSync(path, "utf8"));
}

function toTemplate(raw: z.infer<typeof TemplateSchema>): Template {
  const facts = [...raw.variants.flatMap((v) => v.chain), ...raw.red_herrings];
  return {
    id: raw.id,
    npcs: new Map(raw.npcs.map((n) => [n.id, n])),
    facts: new Map(facts.map((f) => [f.id, { id: f.id, text: f.text }])),
    variants: raw.variants.map((v) => ({ id: v.id, description: v.description })),
  };
}

export function loadGameData(dataDir: string = DATA_DIR): GameData {
  const templateDir = join(dataDir, "game/case/templates");
  const templates = readdirSync(templateDir)
    .filter((f) => f.endsWith(".json"))
    .map((f) => toTemplate(TemplateSchema.parse(readJson(join(templateDir, f)))));

  const dialogue = DialogueSchema.parse(readJson(join(dataDir, "game/dialogue/dialogue_offline.json")));
  const questionsByNpc = new Map(
    Object.entries(dialogue.npcs).map(([npcId, npc]) => [
      npcId,
      new Map(
        npc.questions.map((q) => [
          q.id,
          { id: q.id, text: q.text, fact: q.fact ?? null, holds: q.holds ?? {}, notHeld: q.not_held },
        ]),
      ),
    ]),
  );

  return { templates: new Map(templates.map((t) => [t.id, t])), questionsByNpc };
}
