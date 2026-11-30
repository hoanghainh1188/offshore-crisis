class_name ReportForm
extends Control
## The 5 PM report form (specs/incident-report): four free-text sections with a hard
## per-section limit, a read-only list of this run's clues, and one choice per run, either
## Submit report or Submit nothing. No countdown: the clock is already stopped. Run stores
## the choice; this screen only emits it.

## Emitted once, with the submitted report or IncidentReport.none().
signal report_chosen(report: IncidentReport)

const SECTION_EDIT_HEIGHT: float = 44.0
const EMPTY_CLUES_TEXT: String = "You found no clues today."
const CONFIRM_TEXT: String = "Go into the meeting with no report?\nThe client will see that you brought nothing."
const LABEL_COLOR: Color = Color(0.86, 0.83, 0.76, 1)
const MUTED_COLOR: Color = Color(0.55, 0.56, 0.6, 1)
const PINNED_COLOR: Color = Color(0.95, 0.55, 0.3, 1)
const MODIFIER_KEYS: Array[Key] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]

## Set before the form enters the tree; tests point it at a fixture.
@export var data_path: String = ReportFormData.DEFAULT_PATH

var _data: ReportFormData
var _edits: Dictionary[StringName, TextEdit] = {}
var _labels: Dictionary[StringName, Label] = {}
var _counters: Dictionary[StringName, Label] = {}
## Last text each section accepted, to undo a keystroke that would pass the limit.
var _accepted: Dictionary[StringName, String] = {}
var _clue_entries: Array[ReportClueList.Entry] = []
var _chosen: bool = false
## False until the first fresh key press: echoes of a key held from the office must not
## type into the first section (design D4).
var _typing_armed: bool = false

@onready var _time_label: Label = %TimeLabel
@onready var _instruction_label: Label = %InstructionLabel
@onready var _sections_box: VBoxContainer = %Sections
@onready var _clue_box: VBoxContainer = %ClueList
@onready var _clue_scroll: ScrollContainer = %ClueScroll
@onready var _submit_button: Button = %SubmitButton
@onready var _nothing_button: Button = %SubmitNothingButton
@onready var _confirm_dialog: ConfirmationDialog = %ConfirmDialog


func _ready() -> void:
	_nothing_button.pressed.connect(_on_nothing_pressed)
	_confirm_dialog.dialog_text = CONFIRM_TEXT
	_confirm_dialog.confirmed.connect(_on_nothing_confirmed)
	_data = ReportFormData.load_from(data_path)
	if _data == null:
		# Loud on purpose, but never a dead end: Submit nothing still ends the day.
		push_error("[report] form data failed to load: %s" % ReportFormData.last_error)
		_submit_button.disabled = true
		_nothing_button.grab_focus()
		return
	_time_label.text = RunClock.format_office_time(RunClock.END_MINUTES)
	_instruction_label.text = _data.instruction
	for section: ReportFormData.Section in _data.sections:
		_add_section(section)
	_build_clue_list()
	_submit_button.pressed.connect(_on_submit_pressed)
	_update_submit()
	_edits[ReportFormData.SECTION_IDS[0]].grab_focus()


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	if not _typing_armed:
		if key.echo:
			get_viewport().set_input_as_handled()
			return
		# A modifier alone (Shift, Ctrl, ...) is not a fresh key: the held key may still repeat.
		if not MODIFIER_KEYS.has(key.keycode):
			_typing_armed = true
	var focused: Control = get_viewport().gui_get_focus_owner()
	# values() is typed Array[TextEdit]: has() on a Button logs an engine error, so check the type first.
	if not focused is TextEdit or not _edits.values().has(focused):
		return
	# TextEdit would insert a tab; on this form Tab moves between fields instead.
	if key.is_action_pressed(&"ui_focus_next", true, true) or key.is_action_pressed(&"ui_focus_prev", true, true):
		var step: int = -1 if key.shift_pressed else 1
		_focus_step(focused, step)
		get_viewport().set_input_as_handled()


# --- Accessors for tests and later screens ---------------------------------------------

func section_edit(id: StringName) -> TextEdit:
	return _edits.get(id)


func section_label(id: StringName) -> Label:
	return _labels.get(id)


func counter_label(id: StringName) -> Label:
	return _counters.get(id)


func clue_entries() -> Array[ReportClueList.Entry]:
	return _clue_entries


func clue_row(index: int) -> Control:
	return _clue_box.get_child(index) as Control


## All text shown in the clue list, for checks that it matches the cards.
func clue_list_text() -> String:
	var parts: PackedStringArray = []
	for control: Control in clue_controls():
		if control is Label:
			parts.append((control as Label).text)
	return "\n".join(parts)


func clue_pinned_tags() -> int:
	return _clue_box.find_children("PinnedTag", "Label", true, false).size()


## The clue column and everything in it.
func clue_controls() -> Array[Control]:
	var result: Array[Control] = [_clue_scroll, _clue_box]
	for node: Node in _clue_box.find_children("*", "Control", true, false):
		result.append(node as Control)
	return result


# --- Building ----------------------------------------------------------------------------

func _add_section(section: ReportFormData.Section) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Section_%s" % section.id
	box.add_theme_constant_override(&"separation", 1)
	var head: HBoxContainer = HBoxContainer.new()
	var label: Label = _small_label(section.label(), LABEL_COLOR, 10)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var counter: Label = _small_label("", MUTED_COLOR, 8)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(label)
	head.add_child(counter)
	var edit: TextEdit = TextEdit.new()
	edit.name = "Edit_%s" % section.id
	edit.custom_minimum_size = Vector2(0.0, SECTION_EDIT_HEIGHT)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.add_theme_font_size_override(&"font_size", 9)
	edit.placeholder_text = section.meaning
	edit.text_changed.connect(_on_text_changed.bind(section.id))
	box.add_child(head)
	box.add_child(edit)
	_sections_box.add_child(box)
	_edits[section.id] = edit
	_labels[section.id] = label
	_counters[section.id] = counter
	_accepted[section.id] = ""
	_update_counter(section.id)


func _build_clue_list() -> void:
	if GameState.truth_sheet != null:
		_clue_entries = ReportClueList.entries(GameState.revealed_fact_ids, GameState.clue_board,
			GameState.truth_sheet, GameState.case_template())
	if _clue_entries.is_empty():
		var empty: Label = _small_label(EMPTY_CLUES_TEXT, MUTED_COLOR, 9)
		empty.name = "EmptyClues"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_clue_box.add_child(empty)
		return
	for entry: ReportClueList.Entry in _clue_entries:
		_clue_box.add_child(_clue_row(entry))


func _clue_row(entry: ReportClueList.Entry) -> Control:
	var row: VBoxContainer = VBoxContainer.new()
	row.name = "Clue_%s" % entry.fact_id
	row.add_theme_constant_override(&"separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	if entry.pinned:
		var tag: Label = _small_label("Pinned", PINNED_COLOR, 8)
		tag.name = "PinnedTag"
		row.add_child(tag)
	var text: Label = _small_label(entry.text, LABEL_COLOR, 9)
	text.name = "ClueText"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(text)
	var source: Label = _small_label("— %s" % entry.source, MUTED_COLOR, 8)
	source.name = "ClueSource"
	row.add_child(source)
	return row


static func _small_label(text: String, color: Color, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", size)
	# Wheel events pass up so the clue column scrolls; nothing here reacts to clicks.
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.focus_mode = Control.FOCUS_NONE
	return label


# --- Input rules ----------------------------------------------------------------------

func _on_text_changed(id: StringName) -> void:
	var edit: TextEdit = _edits[id]
	if edit.text.length() > _data.max_chars_per_section:
		var kept: Array = fit_to_limit(_accepted[id], edit.text, _data.max_chars_per_section)
		edit.text = kept[0]
		_set_caret_offset(edit, kept[1])
	_accepted[id] = edit.text
	_update_counter(id)
	_update_submit()


## Cuts only the newly inserted part so the text fits the limit, whether it came from a
## keystroke, a paste in the middle, or a paste over a selection. Text the player already
## had is never removed. Returns [kept text, caret offset after the kept insert].
static func fit_to_limit(previous: String, current: String, limit: int) -> Array:
	var prefix: int = 0
	var shortest: int = mini(previous.length(), current.length())
	while prefix < shortest and previous[prefix] == current[prefix]:
		prefix += 1
	var suffix: int = 0
	while suffix < shortest - prefix \
			and previous[previous.length() - 1 - suffix] == current[current.length() - 1 - suffix]:
		suffix += 1
	var inserted: String = current.substr(prefix, current.length() - prefix - suffix)
	var room: int = maxi(limit - prefix - suffix, 0)
	var kept_insert: String = inserted.left(room)
	var kept: String = current.left(prefix) + kept_insert + current.right(suffix)
	return [kept, prefix + kept_insert.length()]


func _update_counter(id: StringName) -> void:
	_counters[id].text = "%d / %d" % [_edits[id].text.length(), _data.max_chars_per_section]


func _update_submit() -> void:
	_submit_button.disabled = _chosen or IncidentReport.is_blank(_texts())


func _texts() -> Dictionary[StringName, String]:
	var texts: Dictionary[StringName, String] = {}
	for id: StringName in _edits:
		texts[id] = _edits[id].text
	return texts


## Tab order: the four sections, then the enabled buttons. The clue list never takes focus.
func _focus_step(from: Control, step: int) -> void:
	var order: Array[Control] = []
	for id: StringName in ReportFormData.SECTION_IDS:
		order.append(_edits[id])
	for button: Button in [_submit_button, _nothing_button]:
		if not button.disabled:
			order.append(button)
	var index: int = order.find(from)
	order[posmod(index + step, order.size())].grab_focus()


static func _caret_offset(edit: TextEdit) -> int:
	var offset: int = 0
	for line: int in edit.get_caret_line():
		offset += edit.get_line(line).length() + 1
	return offset + edit.get_caret_column()


static func _set_caret_offset(edit: TextEdit, offset: int) -> void:
	var remaining: int = clampi(offset, 0, edit.text.length())
	for line: int in edit.get_line_count():
		var length: int = edit.get_line(line).length()
		if remaining <= length:
			edit.set_caret_line(line)
			edit.set_caret_column(remaining)
			return
		remaining -= length + 1
	edit.set_caret_line(edit.get_line_count() - 1)
	edit.set_caret_column(edit.get_line(edit.get_line_count() - 1).length())


# --- Choice ----------------------------------------------------------------------------

func _on_submit_pressed() -> void:
	if _chosen or IncidentReport.is_blank(_texts()):
		return
	_choose(IncidentReport.from_sections(_texts()))


func _on_nothing_pressed() -> void:
	if _chosen:
		return
	_confirm_dialog.popup_centered()
	# Cancel first, so a stray Enter does not throw a report away (design D5).
	_confirm_dialog.get_cancel_button().grab_focus()


func _on_nothing_confirmed() -> void:
	if _chosen:
		return
	_choose(IncidentReport.none())


func _choose(report: IncidentReport) -> void:
	_chosen = true
	_submit_button.disabled = true
	_nothing_button.disabled = true
	for edit: TextEdit in _edits.values():
		edit.editable = false
	report_chosen.emit(report)
