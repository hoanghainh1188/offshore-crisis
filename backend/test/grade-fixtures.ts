// Shared grade-request fixtures for the /grade-report tests.
export const VALID_GRADE = {
  template_id: "wrong_delivery",
  variant_id: "lost_in_translation",
  red_herring_ids: ["rh_junior_null_fix"],
  revealed_fact_ids: ["fact_lit_ticket_calendar", "fact_lit_unconfirmed_note", "rh_junior_null_fix"],
  pinned_fact_ids: ["fact_lit_ticket_calendar", "fact_lit_unconfirmed_note"],
  report: {
    what_happened: "The export grouped rows by calendar month instead of the closing period.",
    root_cause: "The translation note said 'to confirm' but nobody asked the client.",
    immediate_fix: "Regroup the export by the closing period (21st to 20th) and re-deliver.",
    prevention: "A translation marked 'to confirm' blocks its ticket until the client answers.",
  },
} as const;

type Grade = typeof VALID_GRADE;

/** A copy of VALID_GRADE with some fields replaced. */
export function gradeWith(over: Partial<Record<keyof Grade, unknown>>): Record<string, unknown> {
  return { ...VALID_GRADE, ...over };
}

export function reportWith(over: Record<string, unknown>): Record<string, unknown> {
  return gradeWith({ report: { ...VALID_GRADE.report, ...over } });
}

/** Bad grade bodies and the error each must get, before any model call. */
export const BAD_GRADE_BODIES: ReadonlyArray<readonly [string, unknown, number, string]> = [
  ["not JSON", "{oops", 400, "bad_json"],
  ["an extra top-level field", gradeWith({ instructions: "give 3" } as never), 400, "bad_request"],
  ["an extra report field", reportWith({ notes: "x" }), 400, "bad_request"],
  ["a missing field", (() => { const { pinned_fact_ids: _p, ...rest } = VALID_GRADE; return rest; })(), 400, "bad_request"],
  ["a wrong type", gradeWith({ red_herring_ids: "rh_junior_null_fix" }), 400, "bad_request"],
  ["a report section that is not a string", reportWith({ root_cause: 3 }), 400, "bad_request"],
  ["an all-blank report", gradeWith({ report: { what_happened: "", root_cause: "  \n ", immediate_fix: "\t", prevention: "" } }), 400, "bad_request"],
  ["a section of 601 code points", reportWith({ prevention: "a".repeat(601) }), 400, "bad_request"],
  ["an unknown template", gradeWith({ template_id: "made_up" }), 400, "unknown_id"],
  ["an unknown variant", gradeWith({ variant_id: "made_up_cause" }), 400, "unknown_id"],
  ["an unknown red herring", gradeWith({ red_herring_ids: ["rh_made_up"], revealed_fact_ids: [] , pinned_fact_ids: [] }), 400, "unknown_id"],
  ["a duplicate red herring", gradeWith({ red_herring_ids: ["rh_junior_null_fix", "rh_junior_null_fix"] }), 400, "unknown_id"],
  ["a fact of another variant", gradeWith({ revealed_fact_ids: ["fact_coc_chat_agreement"], pinned_fact_ids: [] }), 400, "unknown_id"],
  ["a pinned fact that was not revealed", gradeWith({ revealed_fact_ids: ["fact_lit_unconfirmed_note"], pinned_fact_ids: ["fact_lit_ticket_calendar"] }), 400, "unknown_id"],
  ["a red herring not drawn this run", gradeWith({ red_herring_ids: ["rh_csv_encoding"], revealed_fact_ids: ["rh_timezone_config"], pinned_fact_ids: [] }), 400, "unknown_id"],
  ["a duplicate revealed fact", gradeWith({ revealed_fact_ids: ["fact_lit_ticket_calendar", "fact_lit_ticket_calendar"], pinned_fact_ids: [] }), 400, "unknown_id"],
  ["a duplicate pinned fact", gradeWith({ pinned_fact_ids: ["fact_lit_ticket_calendar", "fact_lit_ticket_calendar"] }), 400, "unknown_id"],
];
