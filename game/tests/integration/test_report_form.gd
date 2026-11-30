extends GutTest
## The 5 PM report form screen (specs/incident-report).

const FORM_SCENE: PackedScene = preload("res://report/report_form.tscn")
const LIMIT_300: String = "res://tests/fixtures/report/limit_300.json"
const IDS: Array[StringName] = ReportFormData.SECTION_IDS

var _chosen: Array[IncidentReport] = []


func before_each() -> void:
	GameState.reset_run()
	_chosen = []


func after_each() -> void:
	GameState.reset_run()


func _make_form(data_path: String = ReportFormData.DEFAULT_PATH) -> ReportForm:
	var form: ReportForm = FORM_SCENE.instantiate() as ReportForm
	form.data_path = data_path
	form.report_chosen.connect(func(report: IncidentReport) -> void: _chosen.append(report))
	add_child_autofree(form)
	await wait_process_frames(2)
	return form


## Types like the player: at the caret, then lets TextEdit emit its deferred text_changed.
func _type(form: ReportForm, id: StringName, text: String) -> void:
	var edit: TextEdit = form.section_edit(id)
	edit.grab_focus()
	edit.insert_text_at_caret(text)
	await wait_process_frames(2)


func _key(key: Key, unicode: int = 0, echo: bool = false, shift: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.unicode = unicode
	event.pressed = true
	event.echo = echo
	event.shift_pressed = shift
	Input.parse_input_event(event)
	await wait_process_frames(2)
	if echo:
		return
	var release: InputEventKey = event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await wait_process_frames(2)


func _reveal(count: int) -> Array[StringName]:
	GameState.start_case(42)
	var ids: Array[StringName] = []
	for id: StringName in GameState.truth_sheet.knowledge.keys():
		if ids.size() == count:
			break
		GameState.reveal_fact(id)
		ids.append(id)
	return ids


# --- Sections -----------------------------------------------------------------------

func test_four_empty_sections_in_order() -> void:
	var form: ReportForm = await _make_form()
	var labels: Array[String] = []
	for id: StringName in IDS:
		labels.append(form.section_label(id).text)
		assert_eq(form.section_edit(id).text, "", "%s starts empty" % id)
	assert_eq(labels, ["事象 What happened", "原因 Root cause", "対策 Immediate fix", "再発防止 Prevention"] as Array[String])
	assert_string_contains((form.get_node("%InstructionLabel") as Label).text, "English")


## Web has no system fonts: the section terms only draw with the JP subset font.
func test_form_uses_the_japanese_font_theme() -> void:
	var form: ReportForm = await _make_form()
	assert_eq(form.theme.default_font.resource_path, "res://fonts/noto_sans_jp_subset.ttf")
	var label: Label = form.section_label(&"what_happened")
	assert_eq(label.get_theme_font(&"font").resource_path, "res://fonts/noto_sans_jp_subset.ttf")


func test_header_shows_five_pm() -> void:
	var form: ReportForm = await _make_form()
	assert_eq((form.get_node("%TimeLabel") as Label).text, "17:00")
	assert_eq((form.get_node("%HeaderLabel") as Label).text,
		"The meeting with the client is starting. Your report is due.")


func test_labels_come_from_data() -> void:
	var form: ReportForm = await _make_form(LIMIT_300)
	assert_eq(form.section_label(&"what_happened").text, "事象 Incident")


func test_first_section_has_focus() -> void:
	var form: ReportForm = await _make_form()
	assert_true(form.section_edit(&"what_happened").has_focus())


func test_tab_moves_to_next_section_without_a_tab_character() -> void:
	var form: ReportForm = await _make_form()
	await _key(KEY_TAB)
	assert_true(form.section_edit(&"root_cause").has_focus())
	assert_eq(form.section_edit(&"what_happened").text, "")


func test_shift_tab_moves_back() -> void:
	var form: ReportForm = await _make_form()
	form.section_edit(&"root_cause").grab_focus()
	await _key(KEY_TAB, 0, false, true)
	assert_true(form.section_edit(&"what_happened").has_focus())
	assert_eq(form.section_edit(&"root_cause").text, "")


func test_multi_line_text_is_kept() -> void:
	var form: ReportForm = await _make_form()
	await _type(form, &"root_cause", "line one\nline two")
	assert_eq(form.section_edit(&"root_cause").text, "line one\nline two")


# --- Limit ---------------------------------------------------------------------------

func test_counter_updates_while_typing() -> void:
	var form: ReportForm = await _make_form()
	assert_eq(form.counter_label(&"immediate_fix").text, "0 / 600")
	await _type(form, &"immediate_fix", "twelve chars")
	assert_eq(form.counter_label(&"immediate_fix").text, "12 / 600")


func test_typing_at_the_limit_changes_nothing() -> void:
	var form: ReportForm = await _make_form()
	var full: String = "ab".repeat(300)
	await _type(form, &"prevention", full)
	var edit: TextEdit = form.section_edit(&"prevention")
	edit.set_caret_column(10)
	await _type(form, &"prevention", "x")
	assert_eq(edit.text, full)
	assert_eq(form.counter_label(&"prevention").text, "600 / 600")


func test_pasting_past_the_limit_is_cut() -> void:
	var form: ReportForm = await _make_form()
	var long_text: String = "0123456789".repeat(70)
	await _type(form, &"what_happened", long_text)
	assert_eq(form.section_edit(&"what_happened").text, long_text.left(600))
	assert_eq(form.counter_label(&"what_happened").text, "600 / 600")


func test_paste_in_the_middle_keeps_existing_text() -> void:
	var form: ReportForm = await _make_form()
	var existing: String = "e".repeat(500)
	await _type(form, &"root_cause", existing)
	var edit: TextEdit = form.section_edit(&"root_cause")
	edit.set_caret_column(0)
	await _type(form, &"root_cause", "p".repeat(200))
	assert_eq(edit.text, "p".repeat(100) + existing, "only the pasted part is cut")
	assert_eq(edit.get_caret_column(), 100, "caret ends after the kept paste")


func test_paste_over_a_selection_at_the_limit_is_cut() -> void:
	var form: ReportForm = await _make_form()
	await _type(form, &"immediate_fix", "a".repeat(600))
	var edit: TextEdit = form.section_edit(&"immediate_fix")
	edit.select(0, 0, 0, 10)
	await _type(form, &"immediate_fix", "b".repeat(50))
	assert_eq(edit.text, "b".repeat(10) + "a".repeat(590))
	assert_eq(form.counter_label(&"immediate_fix").text, "600 / 600")


func test_limit_comes_from_data() -> void:
	var form: ReportForm = await _make_form(LIMIT_300)
	for id: StringName in IDS:
		assert_eq(form.counter_label(id).text, "0 / 300")
	await _type(form, &"root_cause", "y".repeat(301))
	assert_eq(form.section_edit(&"root_cause").text.length(), 300)


# --- Submit --------------------------------------------------------------------------

func test_submit_disabled_when_blank() -> void:
	var form: ReportForm = await _make_form()
	var submit: Button = form.get_node("%SubmitButton") as Button
	assert_true(submit.disabled, "disabled on an empty form")
	await _type(form, &"what_happened", "  \n ")
	assert_true(submit.disabled, "whitespace only stays disabled")
	await _type(form, &"root_cause", "x")
	assert_false(submit.disabled)


func test_submit_partial_report_once_with_trimmed_text() -> void:
	var form: ReportForm = await _make_form()
	await _type(form, &"what_happened", "  The wrong file was delivered. \n")
	var submit: Button = form.get_node("%SubmitButton") as Button
	submit.pressed.emit()
	submit.pressed.emit()
	await wait_process_frames(1)
	assert_eq(_chosen.size(), 1, "one choice per run")
	assert_true(_chosen[0].submitted)
	assert_eq(_chosen[0].text_of(&"what_happened"), "The wrong file was delivered.")
	assert_eq(_chosen[0].text_of(&"root_cause"), "")
	assert_true(submit.disabled)
	assert_true((form.get_node("%SubmitNothingButton") as Button).disabled)


func test_submit_full_report() -> void:
	var form: ReportForm = await _make_form()
	for id: StringName in IDS:
		await _type(form, id, " %s text " % id)
	(form.get_node("%SubmitButton") as Button).pressed.emit()
	assert_eq(_chosen.size(), 1)
	for id: StringName in IDS:
		assert_eq(_chosen[0].text_of(id), "%s text" % id)


func test_submit_nothing_asks_first() -> void:
	var form: ReportForm = await _make_form()
	(form.get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	var dialog: ConfirmationDialog = form.get_node("%ConfirmDialog") as ConfirmationDialog
	assert_true(dialog.visible)
	assert_eq(_chosen.size(), 0, "nothing chosen before confirming")
	assert_true(dialog.get_cancel_button().has_focus(), "Cancel has focus by default")


func test_confirm_submit_nothing_keeps_no_text() -> void:
	var form: ReportForm = await _make_form()
	for id: StringName in IDS:
		await _type(form, id, "typed")
	(form.get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	(form.get_node("%ConfirmDialog") as ConfirmationDialog).confirmed.emit()
	assert_eq(_chosen.size(), 1)
	assert_false(_chosen[0].submitted)
	assert_eq(_chosen[0].sections.size(), 0)


func test_cancel_submit_nothing_keeps_text() -> void:
	var form: ReportForm = await _make_form()
	await _type(form, &"root_cause", "kept")
	(form.get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	var dialog: ConfirmationDialog = form.get_node("%ConfirmDialog") as ConfirmationDialog
	dialog.get_cancel_button().pressed.emit()
	await wait_process_frames(2)
	assert_false(dialog.visible)
	assert_eq(_chosen.size(), 0)
	assert_eq(form.section_edit(&"root_cause").text, "kept")
	assert_false((form.get_node("%SubmitNothingButton") as Button).disabled)


func test_no_second_choice_after_submit() -> void:
	var form: ReportForm = await _make_form()
	await _type(form, &"what_happened", "x")
	(form.get_node("%SubmitButton") as Button).pressed.emit()
	(form.get_node("%ConfirmDialog") as ConfirmationDialog).confirmed.emit()
	assert_eq(_chosen.size(), 1)
	assert_true(_chosen[0].submitted)


# --- Held keys -----------------------------------------------------------------------

func test_held_key_echo_types_nothing_until_a_fresh_press() -> void:
	var form: ReportForm = await _make_form()
	var edit: TextEdit = form.section_edit(&"what_happened")
	for i: int in 3:
		await _key(KEY_W, "w".unicode_at(0), true)
	assert_eq(edit.text, "", "echoes of a key held from the office type nothing")
	await _key(KEY_W, "w".unicode_at(0))
	assert_eq(edit.text, "w", "a fresh press types")
	await _key(KEY_W, "w".unicode_at(0), true)
	assert_eq(edit.text, "ww", "echoes after a fresh press type normally")


func test_modifier_press_does_not_arm_typing() -> void:
	var form: ReportForm = await _make_form()
	await _key(KEY_SHIFT)
	await _key(KEY_D, "d".unicode_at(0), true)
	assert_eq(form.section_edit(&"what_happened").text, "", "Shift alone does not let echoes through")


# --- Clue list -----------------------------------------------------------------------

func test_revealed_clues_are_listed_with_card_text_and_source() -> void:
	var ids: Array[StringName] = _reveal(3)
	var form: ReportForm = await _make_form()
	var entries: Array[ReportClueList.Entry] = form.clue_entries()
	assert_eq(entries.size(), 3)
	var list_text: String = form.clue_list_text()
	for id: StringName in ids:
		var card: ClueCard = ClueCard.from_fact(id, GameState.truth_sheet, GameState.case_template())
		assert_string_contains(list_text, card.text)
		assert_string_contains(list_text, card.source)
	assert_false(list_text.contains("You found no clues today."))


func test_pinned_clues_come_first_and_are_marked() -> void:
	var ids: Array[StringName] = _reveal(3)
	GameState.clue_board.pin(ids[2], Vector2.ZERO, GameState.revealed_fact_ids)
	var form: ReportForm = await _make_form()
	var entries: Array[ReportClueList.Entry] = form.clue_entries()
	assert_eq(entries[0].fact_id, ids[2])
	assert_eq(form.clue_pinned_tags(), 1, "exactly one Pinned tag")
	assert_true(form.clue_row(0).find_child("PinnedTag", true, false) != null)
	assert_null(form.clue_row(1).find_child("PinnedTag", true, false))


func test_no_clues_shows_empty_state() -> void:
	GameState.start_case(42)
	var form: ReportForm = await _make_form()
	assert_eq(form.clue_entries().size(), 0)
	assert_string_contains(form.clue_list_text(), "You found no clues today.")


## Clicks on the list are checked in test_report_form_layout.gd, inside a SubViewport.
func test_clue_list_is_not_editable_or_focusable() -> void:
	_reveal(2)
	var form: ReportForm = await _make_form()
	var before: String = form.clue_list_text()
	for control: Control in form.clue_controls():
		assert_eq(control.focus_mode, Control.FOCUS_NONE, "%s takes no focus" % control.name)
		assert_false(control is LineEdit or control is TextEdit or control is BaseButton
			or control is RichTextLabel, "%s is not an input or selectable text" % control.name)
	assert_eq(form.clue_list_text(), before)


func test_focus_skips_the_clue_list() -> void:
	_reveal(3)
	var form: ReportForm = await _make_form()
	assert_true(form.section_edit(&"what_happened").has_focus())
	await _type(form, &"prevention", "x")
	await _key(KEY_TAB)
	assert_true((form.get_node("%SubmitButton") as Button).has_focus(),
		"Tab from the last section goes to Submit report")


func test_key_press_on_a_button_logs_no_error() -> void:
	var form: ReportForm = await _make_form()
	var submit: Button = form.get_node("%SubmitButton") as Button
	submit.grab_focus()
	await _key(KEY_A, KEY_A)
	await _key(KEY_TAB)
	assert_engine_error_count(0, "a key on a focused button must not fail the section check")
	assert_false(submit.has_focus(), "Tab still moves focus off the button")


# --- Broken data ---------------------------------------------------------------------

func test_broken_data_still_allows_submit_nothing() -> void:
	var form: ReportForm = await _make_form("res://tests/fixtures/report/three_sections.json")
	assert_push_error_count(2, "the loader and the form both report the broken file")
	assert_true((form.get_node("%SubmitButton") as Button).disabled)
	(form.get_node("%SubmitNothingButton") as Button).pressed.emit()
	await wait_process_frames(2)
	(form.get_node("%ConfirmDialog") as ConfirmationDialog).confirmed.emit()
	assert_eq(_chosen.size(), 1)
	assert_false(_chosen[0].submitted)
