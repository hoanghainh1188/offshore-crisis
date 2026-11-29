extends GutTest
## Report form at the game's 640x360 viewport with every template fact revealed
## (specs/incident-report "Long list fits the screen", "List is not editable"). Runs in a
## SubViewport because GUT's output panel covers the root viewport.

const FORM_SCENE: PackedScene = preload("res://report/report_form.tscn")
const VIEW_SIZE: Vector2i = Vector2i(640, 360)

var _sub: SubViewport
var _form: ReportForm


func before_each() -> void:
	GameState.reset_run()
	GameState.start_case(42)
	for id: StringName in GameState.truth_sheet.knowledge.keys():
		GameState.reveal_fact(id)
	_sub = SubViewport.new()
	_sub.size = VIEW_SIZE
	_sub.gui_disable_input = false
	add_child_autofree(_sub)
	_form = FORM_SCENE.instantiate() as ReportForm
	_sub.add_child(_form)
	await wait_process_frames(3)


func after_each() -> void:
	GameState.reset_run()


func _inside_view(control: Control) -> bool:
	return Rect2(Vector2.ZERO, Vector2(VIEW_SIZE)).encloses(control.get_global_rect())


func test_every_revealed_fact_is_listed() -> void:
	assert_eq(_form.clue_entries().size(), GameState.truth_sheet.knowledge.size())


func test_sections_and_buttons_stay_on_screen() -> void:
	for id: StringName in ReportFormData.SECTION_IDS:
		assert_true(_inside_view(_form.section_edit(id)), "%s is on screen" % id)
		assert_true(_inside_view(_form.section_label(id)), "%s label is on screen" % id)
	assert_true(_inside_view(_form.get_node("%SubmitButton") as Control))
	assert_true(_inside_view(_form.get_node("%SubmitNothingButton") as Control))
	var scroll: ScrollContainer = _form.get_node("%SectionsScroll") as ScrollContainer
	assert_eq(scroll.get_v_scroll_bar().max_value <= scroll.size.y, true,
		"the four sections fit without scrolling at 640x360")


func test_clue_list_scrolls_inside_its_area() -> void:
	var scroll: ScrollContainer = _form.get_node("%ClueScroll") as ScrollContainer
	assert_true(_inside_view(scroll), "clue column is on screen")
	var last: Control = _form.clue_row(_form.clue_entries().size() - 1)
	scroll.ensure_control_visible(last)
	await wait_process_frames(2)
	assert_true(scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()),
		"the last clue can be scrolled into view")


func test_click_on_a_clue_changes_nothing() -> void:
	var before: String = _form.clue_list_text()
	var row: Control = _form.clue_row(0)
	var at: Vector2 = row.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		event.position = at
		event.global_position = at
		_sub.push_input(event, true)
		await wait_process_frames(1)
	assert_eq(_form.clue_list_text(), before)
	assert_eq(GameState.clue_board.pinned_ids().size(), 0)
	for id: StringName in ReportFormData.SECTION_IDS:
		assert_eq(_form.section_edit(id).text, "")
	assert_true(_form.section_edit(&"what_happened").has_focus(), "focus did not move to the list")
