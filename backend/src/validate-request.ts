// Turns a raw body into a fully resolved request, or a rejection. No model call happens
// before this succeeds.
import { z } from "zod";
import { reject, type Result } from "./errors.js";
import type { Fact, GameData, Npc, Question, Template } from "./game-data.js";

export const MAX_BODY_BYTES = 2048;
export const MAX_HISTORY = 3;

const Id = z.string().min(1).max(64);
const HistoryEntry = z.strictObject({ question_id: Id, fact_id: Id.nullable() });
const RequestSchema = z.strictObject({
  template_id: Id,
  npc_id: Id,
  attitude: Id,
  question_id: Id,
  fact_id: Id.nullable(),
  history: z.array(HistoryEntry).max(MAX_HISTORY),
});

export type RawRequest = z.infer<typeof RequestSchema>;

export interface ResolvedTurn {
  readonly question: Question;
  readonly fact: Fact | null;
  /** The pre-written line for this turn, attitude and holds / not-held. */
  readonly line: string;
}

export interface ResolvedRequest {
  readonly template: Template;
  readonly npc: Npc;
  readonly attitude: string;
  readonly turn: ResolvedTurn;
  readonly history: readonly ResolvedTurn[];
  /** The only tags an accepted reply may carry. */
  readonly expectedReveal: readonly string[];
}

export function parseBody(text: string): Result<RawRequest> {
  if (Buffer.byteLength(text, "utf8") > MAX_BODY_BYTES) return reject(413, "too_large");
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    return reject(400, "bad_json");
  }
  const parsed = RequestSchema.safeParse(json);
  return parsed.success ? { ok: true, value: parsed.data } : reject(400, "bad_request");
}

function resolveTurn(
  questions: ReadonlyMap<string, Question>,
  template: Template,
  attitude: string,
  questionId: string,
  factId: string | null,
): ResolvedTurn | null {
  const question = questions.get(questionId);
  if (!question) return null;
  if (factId !== null && factId !== question.fact) return null;
  const fact = factId === null ? null : (template.facts.get(factId) ?? null);
  if (factId !== null && !fact) return null;
  const line = fact ? question.holds[attitude] : question.notHeld[attitude];
  return line ? { question, fact, line } : null;
}

export function resolveRequest(raw: RawRequest, data: GameData): Result<ResolvedRequest> {
  const unknown = reject(400, "unknown_id");
  const template = data.templates.get(raw.template_id);
  const npc = template?.npcs.get(raw.npc_id);
  const questions = data.questionsByNpc.get(raw.npc_id);
  if (!template || !npc || !questions || !npc.attitudes.includes(raw.attitude)) return unknown;

  const turn = resolveTurn(questions, template, raw.attitude, raw.question_id, raw.fact_id);
  if (!turn) return unknown;

  const history: ResolvedTurn[] = [];
  for (const entry of raw.history) {
    const past = resolveTurn(questions, template, raw.attitude, entry.question_id, entry.fact_id);
    if (!past) return unknown;
    history.push(past);
  }

  return {
    ok: true,
    value: {
      template,
      npc,
      attitude: raw.attitude,
      turn,
      history,
      expectedReveal: turn.fact ? [turn.fact.id] : [],
    },
  };
}
