extends GutTest
## Clue list beside the report form (specs/incident-report "Report form lists the revealed
## clues"): pinned first in pin order, then the rest in reveal order, card text unchanged.

var _template: CaseTemplate
var _sheet: TruthSheet


func before_all() -> void:
	_template = GameState.case_template()
	_sheet = CaseGenerator.new().generate(_template, 42)


func _ids(entries: Array[ReportClueList.Entry]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: ReportClueList.Entry in entries:
		ids.append(entry.fact_id)
	return ids


func _three() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _sheet.knowledge.keys():
		ids.append(id)
	return ids.slice(0, 3)


func test_no_reveals_is_empty() -> void:
	var empty: Array[StringName] = []
	assert_eq(ReportClueList.entries(empty, ClueBoardState.new(), _sheet, _template).size(), 0)


func test_pinned_first_then_reveal_order() -> void:
	var revealed: Array[StringName] = _three()
	var board: ClueBoardState = ClueBoardState.new()
	board.pin(revealed[2], Vector2.ZERO, revealed)
	var entries: Array[ReportClueList.Entry] = ReportClueList.entries(revealed, board, _sheet, _template)
	assert_eq(_ids(entries), [revealed[2], revealed[0], revealed[1]] as Array[StringName])
	assert_true(entries[0].pinned)
	assert_false(entries[1].pinned)
	assert_false(entries[2].pinned)


func test_pinned_keeps_pin_order() -> void:
	var revealed: Array[StringName] = _three()
	var board: ClueBoardState = ClueBoardState.new()
	board.pin(revealed[2], Vector2.ZERO, revealed)
	board.pin(revealed[0], Vector2.ZERO, revealed)
	var entries: Array[ReportClueList.Entry] = ReportClueList.entries(revealed, board, _sheet, _template)
	assert_eq(_ids(entries), [revealed[2], revealed[0], revealed[1]] as Array[StringName])


func test_pinned_but_not_revealed_is_skipped() -> void:
	var all: Array[StringName] = _three()
	var board: ClueBoardState = ClueBoardState.new()
	board.pin(all[1], Vector2.ZERO, all)
	var revealed: Array[StringName] = [all[0]]
	assert_eq(_ids(ReportClueList.entries(revealed, board, _sheet, _template)), revealed)


func test_text_and_source_match_clue_cards() -> void:
	for seed_value: int in 10:
		var sheet: TruthSheet = CaseGenerator.new().generate(_template, seed_value)
		var revealed: Array[StringName] = []
		for id: StringName in sheet.knowledge.keys():
			revealed.append(id)
		for entry: ReportClueList.Entry in ReportClueList.entries(revealed, ClueBoardState.new(), sheet, _template):
			var card: ClueCard = ClueCard.from_fact(entry.fact_id, sheet, _template)
			assert_eq(entry.text, card.text)
			assert_eq(entry.source, card.source)
			assert_ne(entry.text, "", "every revealed fact has text")
