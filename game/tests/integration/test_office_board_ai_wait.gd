extends GutTest
## The board key does nothing while an AI reply is pending (specs/clue-board).

var _room: OfficeRoom
var _dialogue: DialoguePanel
var _board: ClueBoard
var _fake: FakeTransport
var _saved_config: AIConfig


func before_each() -> void:
	_saved_config = GameState.ai_config
	GameState.reset_run()
	var config: AIConfig = AIConfig.new()
	config.backend_url = "http://backend.test/npc-reply"
	config.timeout_seconds = 5.0
	GameState.ai_config = config
	_fake = FakeTransport.new()
	AIClient.set_transport(_fake)
	GameState.start_case(42)
	_room = (load("res://office/office_room.tscn") as PackedScene).instantiate() as OfficeRoom
	add_child_autofree(_room)
	_dialogue = _room.get_node("DialoguePanel") as DialoguePanel
	_board = _room.get_node("ClueBoard") as ClueBoard
	await wait_physics_frames(2)


func after_each() -> void:
	GameState.ai_config = _saved_config
	AIClient.set_transport(HttpTransport.new())
	GameState.reset_run()


func _press_board_key() -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_C
	event.physical_keycode = KEY_C
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	var release: InputEventKey = event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await wait_process_frames(2)


func test_board_key_ignored_while_waiting() -> void:
	_dialogue.open(&"linh")
	_dialogue.question_button(&"linh_release_work").pressed.emit()
	assert_true(_dialogue.is_waiting())
	await _press_board_key()
	assert_false(_board.is_open())
	assert_true(_dialogue.is_waiting(), "panel keeps waiting")


func test_board_opens_over_the_panel_when_nothing_is_pending() -> void:
	_dialogue.open(&"linh")
	await _press_board_key()
	assert_true(_board.is_open())
