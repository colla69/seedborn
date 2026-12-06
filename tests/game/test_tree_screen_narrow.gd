extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const Phone := preload("res://tests/ui/phone.gd")

const ROOT := "seed_of_life"
## Wide enough for the seed of life in a column of its own.
const WIDE := Vector2i(1280, 1280)


func test_on_a_phone_the_map_is_no_wider_than_the_screen_for_20_seeds() -> void:
	for seed_value: int in 20:
		var phone := _open_phone(GameState.new_game(seed_value, seed_value % 2 == 0))
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var label := "seed %d" % seed_value
		var scroll: ScrollContainer = screen.get_node("%Scroll")
		var canvas: Control = screen.get_node("%Canvas")
		assert_true(screen.is_narrow(), label)
		assert_true(canvas.size.x <= scroll.size.x, "%s: %d px" % [label, canvas.size.x])
		assert_true(not scroll.get_meta(Phone.PAN_META), label)
		phone.free()


func test_on_a_phone_the_seed_stands_in_a_row_above_the_tier_1_traits() -> void:
	var game := GameState.new_game(42, true)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var canvas: Control = screen.get_node("%Canvas")
	var root := (canvas.get_node(ROOT) as Button).get_rect()
	for entry: Dictionary in game.tree:
		if entry["id"] == ROOT:
			continue
		var rect := (canvas.get_node(NodePath(entry["id"])) as Button).get_rect()
		assert_true(rect.position.y >= root.end.y, "%s below the seed" % entry["id"])
		if int(entry["tier"]) == 1:
			assert_eq(rect.position.x, root.position.x, "%s under the seed" % entry["id"])
			var line: PackedVector2Array = screen.parent_line(ROOT, entry["id"])
			assert_eq(line[0], Vector2(root.position.x, root.get_center().y), "from the seed")
			assert_eq(line[-1], Vector2(rect.position.x, rect.get_center().y), "to the trait")
			assert_true(line[1].x >= 0.0, "the trunk is on the map")
	phone.free()


func test_on_a_wide_screen_the_seed_keeps_its_own_column() -> void:
	# The headless test window is 1280 px wide.
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(GameState.new_game(42, true))
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	_expect_wide(screen)
	screen.free()


func test_the_layout_follows_a_resized_window() -> void:
	var phone := _open_phone(GameState.new_game(42, true))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	assert_true(screen.is_narrow(), "narrow at first")
	phone.size = WIDE
	await Phone.lay_out()
	_expect_wide(screen)
	phone.size = Phone.SIZE
	await Phone.lay_out()
	assert_true(screen.is_narrow(), "narrow again")
	phone.free()


func _expect_wide(screen: Control) -> void:
	var canvas: Control = screen.get_node("%Canvas")
	var root := (canvas.get_node(ROOT) as Button).get_rect()
	assert_true(not screen.is_narrow(), "wide")
	assert_true((screen.get_node("%Scroll") as ScrollContainer).get_meta(Phone.PAN_META), "pans")
	for button: Button in canvas.get_children():
		if button.name != ROOT:
			assert_true(button.position.x > root.end.x, "%s right of the seed" % button.name)


func _open_phone(game: RefCounted) -> SubViewport:
	return Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
