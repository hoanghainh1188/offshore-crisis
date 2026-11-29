import { describe, expect, it } from "vitest";
import { buildPrompt } from "../src/build-prompt.js";
import { loadGameData } from "../src/game-data.js";
import { loadPrompt } from "../src/prompt-loader.js";
import { resolveRequest, type RawRequest } from "../src/validate-request.js";

const data = loadGameData();
const prompt = loadPrompt("v1");
const dialogue = data.questionsByNpc;
const template = data.templates.get("wrong_delivery")!;

function resolve(raw: RawRequest) {
  const result = resolveRequest(raw, data);
  if (!result.ok) throw new Error(`unexpected rejection ${result.rejection.error}`);
  return result.value;
}

const base: RawRequest = {
  template_id: "wrong_delivery",
  npc_id: "linh",
  attitude: "defensive",
  question_id: "linh_ticket_wording",
  fact_id: "fact_lit_ticket_calendar",
  history: [],
};

const linhTicket = dialogue.get("linh")!.get("linh_ticket_wording")!;
const factText = template.facts.get("fact_lit_ticket_calendar")!.text;

describe("buildPrompt", () => {
  it("uses the holds line and the fact text for a held fact", () => {
    const built = buildPrompt(resolve(base), prompt);
    expect(built.baseLine).toBe(linhTicket.holds.defensive);
    expect(built.user).toContain(linhTicket.holds.defensive);
    expect(built.user).toContain(factText);
    expect(built.user).toContain("Linh");
    expect(built.user).toContain("Dev lead");
    expect(built.user).toContain(linhTicket.text);
    expect(built.system).toBe(prompt.system);
  });

  it("uses the not-held line and no fact text when fact_id is null", () => {
    const built = buildPrompt(resolve({ ...base, fact_id: null }), prompt);
    expect(built.baseLine).toBe(linhTicket.notHeld.defensive);
    expect(built.user).toContain(linhTicket.notHeld.defensive);
    expect(built.user).not.toContain(factText);
    expect(built.user).not.toContain("fact_lit_ticket_calendar");
  });

  it("adds history question text and pre-written lines", () => {
    const history = [{ question_id: "linh_client_changes", fact_id: "fact_coc_chat_agreement" }];
    const built = buildPrompt(resolve({ ...base, history }), prompt);
    const earlier = dialogue.get("linh")!.get("linh_client_changes")!;
    expect(built.user).toContain(earlier.text);
    expect(built.user).toContain(earlier.holds.defensive);
  });

  it("never leaks variant data or other facts, for every NPC, question and attitude", () => {
    const secrets: string[] = [];
    for (const v of template.variants) secrets.push(v.id, v.description);
    let checked = 0;
    for (const npc of template.npcs.values()) {
      for (const q of dialogue.get(npc.id)?.values() ?? []) {
        for (const attitude of npc.attitudes) {
          for (const factId of q.fact ? [q.fact, null] : [null]) {
            const built = buildPrompt(resolve({ ...base, npc_id: npc.id, attitude, question_id: q.id, fact_id: factId }), prompt);
            const text = built.system + "\n" + built.user;
            for (const s of secrets) expect(text, `${q.id}: leaks "${s}"`).not.toContain(s);
            for (const f of template.facts.values()) {
              if (f.id === factId) continue;
              expect(text, `${q.id}: leaks fact id ${f.id}`).not.toContain(f.id);
              expect(text, `${q.id}: leaks fact text ${f.id}`).not.toContain(f.text);
            }
            checked++;
          }
        }
      }
    }
    expect(checked).toBeGreaterThan(50);
  });
});
