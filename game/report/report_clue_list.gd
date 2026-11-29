class_name ReportClueList
extends RefCounted
## What the clue list beside the report form shows (specs/incident-report): every revealed
## fact, pinned ones first in pin order, then the rest in reveal order. Text and source come
## from ClueCard, so the list can never drift from the clue board.


class Entry:
	extends RefCounted
	var fact_id: StringName
	var text: String
	var source: String
	var pinned: bool = false


static func entries(revealed: Array[StringName], board: ClueBoardState, sheet: TruthSheet,
		template: CaseTemplate) -> Array[Entry]:
	var result: Array[Entry] = []
	for id: StringName in board.pinned_ids():
		if revealed.has(id):
			result.append(_entry(id, true, sheet, template))
	for id: StringName in board.tray_ids(revealed):
		result.append(_entry(id, false, sheet, template))
	return result


static func _entry(id: StringName, pinned: bool, sheet: TruthSheet, template: CaseTemplate) -> Entry:
	var card: ClueCard = ClueCard.from_fact(id, sheet, template)
	var entry: Entry = Entry.new()
	entry.fact_id = id
	entry.text = card.text
	entry.source = card.source
	entry.pinned = pinned
	return entry
