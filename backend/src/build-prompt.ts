// Builds the model input only from the backend's own game data (never from client text).
import type { CheckContext } from "./prompt-checks.js";
import type { PromptFiles } from "./prompt-loader.js";
import type { ResolvedRequest } from "./validate-request.js";

export interface BuiltPrompt {
  readonly system: string;
  readonly user: string;
  readonly baseLine: string;
}

const quote = (s: string) => JSON.stringify(s);

export function buildPrompt(req: ResolvedRequest, prompt: PromptFiles): BuiltPrompt {
  const { npc, attitude, turn, history } = req;
  const lines: string[] = [`NPC: ${npc.name} (${npc.role})`, `ATTITUDE: ${attitude}`];

  if (history.length > 0) {
    lines.push("EARLIER IN THIS CONVERSATION:");
    for (const past of history) {
      lines.push(`- Player: ${quote(past.question.text)}`, `  ${npc.name}: ${quote(past.line)}`);
    }
  }

  lines.push(`QUESTION: ${quote(turn.question.text)}`);
  lines.push(turn.fact ? `FACT (${turn.fact.id}): ${quote(turn.fact.text)}` : "FACT: none");
  lines.push(`BASE LINE: ${quote(turn.line)}`);
  lines.push(`EXPECTED TAGS: ${JSON.stringify(req.expectedReveal)}`);

  return { system: prompt.system, user: lines.join("\n"), baseLine: turn.line };
}

/** What a reply to this request is checked against (runtime and prompt tests). */
export function checkContext(req: ResolvedRequest): CheckContext {
  return {
    baseLine: req.turn.line,
    factText: req.turn.fact?.text ?? null,
    expectedReveal: req.expectedReveal,
    names: [...req.template.npcs.values()].map((n) => n.name),
  };
}
