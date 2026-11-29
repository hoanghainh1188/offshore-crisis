class_name NpcReplyRequest
extends RefCounted
## Builds the ids-only body of POST /npc-reply (specs/npc-ai-reply, ai-backend). The
## server looks up every text itself, so no text from the game is ever sent.

const MAX_HISTORY: int = 3


## `earlier` is the questions already asked to this NPC this run, oldest first.
static func build(template_id: StringName, sheet: TruthSheet, npc_id: StringName,
		question: DialogueData.Question, earlier: Array[DialogueData.Question]) -> Dictionary:
	var history: Array[Dictionary] = []
	for past: DialogueData.Question in earlier.slice(maxi(earlier.size() - MAX_HISTORY, 0)):
		history.append({"question_id": String(past.id), "fact_id": _fact_id(past, npc_id, sheet)})
	return {
		"template_id": String(template_id),
		"npc_id": String(npc_id),
		"attitude": String(DialogueRules.attitude_for(question, npc_id, sheet)),
		"question_id": String(question.id),
		"fact_id": _fact_id(question, npc_id, sheet),
		"history": history,
	}


## Same holds rule as the shown answer, so the request cannot drift from it.
static func _fact_id(question: DialogueData.Question, npc_id: StringName, sheet: TruthSheet) -> Variant:
	return String(question.fact) if DialogueRules.holds(question, npc_id, sheet) else null
