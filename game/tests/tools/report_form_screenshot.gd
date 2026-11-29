extends Node
## Saves a screenshot of the report form with the longest clue texts revealed, for layout
## review at 640x360 (report-form task 3.3). A scene, not a -s script, so autoloads exist.
## Needs a display, not --headless:
##   godot --path game res://tests/tools/report_form_screenshot.tscn -- <out.png>


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://report_form.png"
	var template: CaseTemplate = GameState.case_template()
	var best_seed: int = 0
	var best_length: int = -1
	for seed_value: int in 100:
		var sheet: TruthSheet = CaseGenerator.new().generate(template, seed_value)
		var length: int = 0
		for fact: CaseTemplate.Fact in sheet.chain + sheet.red_herrings:
			length += fact.text.length()
		if length > best_length:
			best_length = length
			best_seed = seed_value
	GameState.start_case(best_seed)
	var ids: Array = GameState.truth_sheet.knowledge.keys()
	for id: StringName in ids:
		GameState.reveal_fact(id)
	GameState.clue_board.pin(ids[0], Vector2.ZERO, GameState.revealed_fact_ids)
	var form: ReportForm = (load("res://report/report_form.tscn") as PackedScene).instantiate() as ReportForm
	add_child(form)
	for i: int in 10:
		await get_tree().process_frame
	form.section_edit(&"what_happened").insert_text_at_caret(
		"At 10:00 the client received the March sales file instead of the April one.")
	for i: int in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("[screenshot] seed %d saved %s" % [best_seed, out])
	get_tree().quit()
