class_name DialoguePanel
extends CanvasLayer
## Question-and-answer panel for an NPC (specs/npc-dialogue). Layer 5 like the artifact
## viewer, under the office clock (layer 10): the clock keeps running while talking,
## except while an AI reply is pending (specs/npc-ai-reply).
## This panel owns the AI ask: wait state, clock pause, reply check and fallback.
## AIClient only moves bytes.

## Emitted when the panel closes (Close button or Esc).
signal closed
## Emitted once per fallback to the pre-written line, with a short safe reason code.
signal ai_fallback(npc_id: StringName, question_id: StringName, reason: String)

const DIALOGUE_PATH: String = "res://dialogue/dialogue_offline.json"
const ASKED_MARK: String = "✓ "
const WAITING_TEXT: String = "…"
## RunClock pause reason while a reply is pending.
const AI_WAIT: StringName = &"ai_wait"

var _data: DialogueData
var _npc_id: StringName = &""
var _buttons: Dictionary[StringName, Button] = {}
## The ask waiting for an AI reply, or null.
var _pending: GameState.PendingAsk = null
var _pending_request_id: int = 0
## The clock paused for the wait. reset_run swaps GameState.clock, so resume this one.
var _paused_clock: RunClock = null

@onready var _name_label: Label = %NpcName
@onready var _role_label: Label = %NpcRole
@onready var _list: VBoxContainer = %QuestionList
@onready var _answer_label: Label = %Answer
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	_data = DialogueData.load_from(DIALOGUE_PATH, GameState.case_template())
	_close_button.pressed.connect(close)
	GameState.fact_revealed.connect(_on_fact_revealed)
	GameState.run_reset.connect(_drop_pending)
	AIClient.npc_reply_finished.connect(_on_npc_reply_finished)


## A pending ask must never outlive the panel, or the clock would stay paused.
func _exit_tree() -> void:
	_drop_pending()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func has_dialogue(npc_id: StringName) -> bool:
	return _data != null and _data.has_npc(npc_id)


func open(npc_id: StringName) -> void:
	_npc_id = npc_id
	var npc: CaseTemplate.Npc = _find_npc(npc_id)
	_name_label.text = npc.display_name if npc != null else String(npc_id)
	_role_label.text = npc.role if npc != null else ""
	_answer_label.text = "Pick a question on the left."
	visible = true
	_rebuild_list()
	if not _buttons.is_empty():
		_buttons.values()[0].grab_focus()


func close() -> void:
	if not visible:
		return
	if is_waiting():
		# Closing finishes the ask with the pre-written line; a late reply is ignored.
		var pending: GameState.PendingAsk = _pending
		_end_wait()
		GameState.finish_ask(pending, pending.answer.text)
	visible = false
	closed.emit()


## True while an AI reply is pending. The clue board stays shut then (specs/clue-board).
func is_waiting() -> bool:
	return _pending != null


func is_open() -> bool:
	return visible


func header_name() -> String:
	return _name_label.text


func header_role() -> String:
	return _role_label.text


func listed_question_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_buttons.keys())
	return ids


func question_button(question_id: StringName) -> Button:
	return _buttons.get(question_id)


func shown_answer() -> String:
	return _answer_label.text


func close_button() -> Button:
	return _close_button


func _rebuild_list() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	if not has_dialogue(_npc_id):
		return
	for question: DialogueData.Question in DialogueRules.visible_questions(
			_data.questions_for(_npc_id), GameState.revealed_fact_ids):
		var button: Button = Button.new()
		button.name = String(question.id)
		button.text = (ASKED_MARK if GameState.is_asked(question.id) else "") + question.text
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_ask.bind(question))
		_list.add_child(button)
		_buttons[question.id] = button


func _ask(question: DialogueData.Question) -> void:
	if is_waiting():
		return
	var pending: GameState.PendingAsk = GameState.begin_ask(_npc_id, question)
	if not pending.is_new or not GameState.can_request_ai():
		_show_and_finish(pending, pending.answer.text)
		return
	_pending = pending
	_answer_label.text = WAITING_TEXT
	_paused_clock = GameState.clock
	_paused_clock.pause(AI_WAIT)
	GameState.count_ai_call()
	var body: Dictionary = NpcReplyRequest.build(GameState.case_template().id, GameState.truth_sheet,
		_npc_id, question, _earlier_questions(_npc_id))
	_pending_request_id = AIClient.send_npc_reply(GameState.ai_config.backend_url, body,
		GameState.ai_config.timeout_seconds)


func _on_npc_reply_finished(request_id: int, result: NpcReplyResult) -> void:
	if not is_waiting() or request_id != _pending_request_id:
		return
	var pending: GameState.PendingAsk = _pending
	var text: String = pending.answer.text
	if not result.ok:
		_log_fallback(pending, result.error)
	elif not NpcReplyCheck.accepts(result.reply, pending.expected_reveal):
		_log_fallback(pending, "check_failed")
	else:
		text = result.reply["line"]
	_end_wait()
	_show_and_finish(pending, text)


func _show_and_finish(pending: GameState.PendingAsk, text: String) -> void:
	_answer_label.text = text
	GameState.finish_ask(pending, text)
	# The reveal may have rebuilt the list, so look the button up again and keep keyboard
	# focus on the question just asked.
	var button: Button = _buttons.get(pending.question.id)
	if button == null:
		return
	if not button.text.begins_with(ASKED_MARK):
		button.text = ASKED_MARK + button.text
	button.grab_focus()


func _end_wait() -> void:
	AIClient.cancel(_pending_request_id)
	_pending = null
	_pending_request_id = 0
	if _paused_clock != null:
		_paused_clock.resume(AI_WAIT)
		_paused_clock = null


## Run reset or panel freed: forget the ask without revealing or charging anything.
func _drop_pending() -> void:
	if is_waiting():
		_end_wait()
		if is_inside_tree():
			_answer_label.text = ""



## Questions already asked to this NPC this run, oldest first (request history).
func _earlier_questions(npc_id: StringName) -> Array[DialogueData.Question]:
	var by_id: Dictionary[StringName, DialogueData.Question] = {}
	for question: DialogueData.Question in _data.questions_for(npc_id):
		by_id[question.id] = question
	var earlier: Array[DialogueData.Question] = []
	for question_id: StringName in GameState.asked_question_ids:
		if by_id.has(question_id):
			earlier.append(by_id[question_id])
	return earlier


## Codes only: never the reply text, the body or the URL.
func _log_fallback(pending: GameState.PendingAsk, reason: String) -> void:
	print("[ai] fallback %s %s reason=%s" % [pending.npc_id, pending.question.id, reason])
	ai_fallback.emit(pending.npc_id, pending.question.id, reason)


## A reveal can unlock a follow-up; refresh so it appears without reopening the panel.
func _on_fact_revealed(_fact_id: StringName) -> void:
	if not visible:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	var focused_id: StringName = StringName(focused.name) if focused != null else &""
	_rebuild_list()
	if _buttons.has(focused_id):
		_buttons[focused_id].grab_focus()


func _find_npc(npc_id: StringName) -> CaseTemplate.Npc:
	var template: CaseTemplate = GameState.case_template()
	if template == null:
		return null
	for npc: CaseTemplate.Npc in template.npcs:
		if npc.id == npc_id:
			return npc
	return null
