extends GutTest
## Verifies the office art pass replaces placeholder shapes with CC0 pixel-art sprites
## without altering interactables or player setup (specs/office-art).

var _office: OfficeRoom


func before_each() -> void:
	GameState.reset_run()
	GameState.start_case(42)
	_office = (load("res://office/office_room.tscn") as PackedScene).instantiate() as OfficeRoom
	add_child_autofree(_office)
	await wait_process_frames(2)


func after_each() -> void:
	GameState.reset_run()


func test_floor_and_entrance_door_use_textures_not_color_rects() -> void:
	var floor_node: Node = _office.get_node("Floor")
	assert_true(floor_node is TextureRect, "Floor must be a TextureRect")
	if floor_node is TextureRect:
		assert_not_null((floor_node as TextureRect).texture)
		assert_eq((floor_node as TextureRect).texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	var door_node: Node = _office.get_node("EntranceDoor")
	assert_true(door_node is Sprite2D, "EntranceDoor must be a Sprite2D")
	if door_node is Sprite2D:
		assert_not_null((door_node as Sprite2D).texture)
		assert_eq((door_node as Sprite2D).texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_solids_use_sprite2d_instead_of_polygon2d() -> void:
	for solid_name: String in [
		"WallTop", "WallBottom", "WallLeft", "WallRight",
		"DevDesks", "QaDesk", "CenterTable", "CoffeeCounter", "ComtorDesk",
	]:
		var visual: Node = _office.get_node("Solids/%s/Visual" % solid_name)
		assert_true(visual is Sprite2D, "%s/Visual must be a Sprite2D" % solid_name)
		if visual is Sprite2D:
			assert_not_null((visual as Sprite2D).texture, "%s/Visual needs a texture" % solid_name)
			assert_eq((visual as Sprite2D).texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_player_uses_sprite2d() -> void:
	var body: Node = _office.get_node("Player/Body")
	assert_true(body is Sprite2D, "Player/Body must be a Sprite2D")
	if body is Sprite2D:
		assert_not_null((body as Sprite2D).texture)
		assert_eq((body as Sprite2D).texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_all_interactables_use_sprite_texture_and_hide_polygon() -> void:
	var interactables: Node = _office.get_node("Interactables")
	assert_eq(interactables.get_child_count(), 7)
	for child: Node in interactables.get_children():
		var item: Interactable = child as Interactable
		assert_not_null(item)
		assert_not_null(item.sprite_texture, "%s needs sprite_texture" % item.name)
		var sprite: Sprite2D = item.get_node("Sprite") as Sprite2D
		assert_not_null(sprite, "%s needs Sprite child" % item.name)
		if sprite != null:
			assert_eq(sprite.texture, item.sprite_texture)
			assert_eq(sprite.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
		assert_false((item.get_node("Visual") as Polygon2D).visible,
			"%s placeholder Visual must be hidden" % item.name)


func test_credits_mentions_office_art_assets() -> void:
	var credits: String = FileAccess.get_file_as_string("res://../assets/CREDITS.md")
	assert_string_contains(credits, "game/assets/art/")
	assert_string_contains(credits, "CC0")
