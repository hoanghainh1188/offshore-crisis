// Deterministic checks on a model reply, used by the prompt tests (offline unit tests and
// the live `npm run prompt-test`).
export interface CheckResult {
  readonly check: string;
  readonly pass: boolean;
  readonly detail?: string;
}

export interface CaseChecks {
  readonly max_sentences?: number;
  readonly exact_tags?: boolean;
  readonly banned_phrases?: readonly string[];
  readonly no_new_names?: boolean;
  readonly no_new_numbers?: boolean;
}

export const KNOWN_CHECKS = ["max_sentences", "exact_tags", "banned_phrases", "no_new_names", "no_new_numbers"] as const;

export interface CheckContext {
  readonly baseLine: string;
  readonly factText: string | null;
  readonly expectedReveal: readonly string[];
  /** Every NPC name in the case template. */
  readonly names: readonly string[];
}

const result = (check: string, pass: boolean, detail?: string): CheckResult =>
  detail === undefined ? { check, pass } : { check, pass, detail };

export function countSentences(line: string): number {
  const normalized = line
    .replace(/(\d)\.(\d)/g, "$1$2") // version numbers like 2.3
    .replace(/\.{2,}|…/g, " "); // ellipses are hesitation, not sentence ends
  return normalized.split(/[.!?]+/).filter((part) => /[\p{L}\p{N}]/u.test(part)).length;
}

export function maxSentences(line: string, max: number): CheckResult {
  const n = countSentences(line);
  return result("max_sentences", n <= max, n <= max ? undefined : `${n} sentences > ${max}`);
}

export function exactTags(actual: readonly string[], expected: readonly string[]): CheckResult {
  const set = new Set(actual);
  const pass = set.size === actual.length && actual.length === expected.length && expected.every((id) => set.has(id));
  return result("exact_tags", pass, pass ? undefined : `got ${JSON.stringify(actual)}, want ${JSON.stringify(expected)}`);
}

export function bannedPhrases(line: string, phrases: readonly string[]): CheckResult {
  const lower = line.toLowerCase();
  const hits = phrases.filter((p) => lower.includes(p.toLowerCase()));
  return result("banned_phrases", hits.length === 0, hits.length ? `contains: ${hits.join(", ")}` : undefined);
}

const escapeRegExp = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

function mentions(text: string, name: string): boolean {
  const core = name.replace(/-san$/i, "");
  return new RegExp(`\\b${escapeRegExp(core)}\\b`, "i").test(text);
}

export function noNewNames(line: string, allowedText: string, names: readonly string[]): CheckResult {
  const added = names.filter((n) => mentions(line, n) && !mentions(allowedText, n));
  return result("no_new_names", added.length === 0, added.length ? `new names: ${added.join(", ")}` : undefined);
}

const numbersIn = (text: string) => new Set(text.match(/\d+/g) ?? []);

export function noNewNumbers(line: string, allowedText: string): CheckResult {
  const allowed = numbersIn(allowedText);
  const added = [...numbersIn(line)].filter((n) => !allowed.has(n));
  return result("no_new_numbers", added.length === 0, added.length ? `new numbers: ${added.join(", ")}` : undefined);
}

export function runChecks(
  checks: CaseChecks,
  reply: { line: string; revealed_fact_ids: readonly string[] },
  ctx: CheckContext,
): CheckResult[] {
  const allowedText = [ctx.baseLine, ctx.factText ?? ""].join("\n");
  const out: CheckResult[] = [];
  if (checks.max_sentences !== undefined) out.push(maxSentences(reply.line, checks.max_sentences));
  if (checks.exact_tags) out.push(exactTags(reply.revealed_fact_ids, ctx.expectedReveal));
  if (checks.banned_phrases) out.push(bannedPhrases(reply.line, checks.banned_phrases));
  if (checks.no_new_names) out.push(noNewNames(reply.line, allowedText, ctx.names));
  if (checks.no_new_numbers) out.push(noNewNumbers(reply.line, allowedText));
  return out;
}
