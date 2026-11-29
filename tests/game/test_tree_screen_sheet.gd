## The details sheet of the tree screen: hidden until a trait is tapped, then over the
## bottom of the tree, with the tapped trait above it.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const GameState := preload("res://src/game/game_state.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")


func test_before_a_tap_the_sheet_is_hidden_and_the_tree_fills_the_screen() -> void:
	var phone := Phone.open(
		TreeScreenScene,
		func(screen: Control) -> void: screen.start_with(GameState.new_game(42, true))
	)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	assert_true(not screen.get_node("%Sheet").visible, "no sheet")
	var scroll_height: float = (screen.get_node("%Scroll") as Control).size.y
	assert_true(scroll_height >= 0.8 * Phone.SIZE.y, "scroll area %d px" % scroll_height)
	phone.free()


func test_a_tap_slides_the_sheet_up_and_the_trait_scrolls_above_it_for_10_seeds() -> void:
	for seed_value: int in 10:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		# The lowest trait of the tree, which must scroll the farthest.
		var lowest: Button = null
		for button: Button in screen.get_node("%Canvas").get_children():
			if lowest == null or button.position.y > lowest.position.y:
				lowest = button
		lowest.pressed.emit()
		await _slide()
		var sheet: Control = screen.get_node("%Sheet")
		var label := "seed %d: %s" % [seed_value, lowest.name]
		assert_true(sheet.visible, label)
		var sheet_rect := sheet.get_global_rect()
		assert_true(is_equal_approx(sheet_rect.end.y, Phone.SIZE.y), "%s: %s" % [label, sheet_rect])
		var button_rect := lowest.get_global_rect()
		var scroll_top := (screen.get_node("%Scroll") as Control).get_global_rect().position.y
		assert_true(button_rect.end.y <= sheet_rect.position.y, "%s above the sheet" % label)
		assert_true(button_rect.position.y >= scroll_top, "%s on screen" % label)
		phone.free()


func test_close_and_a_tap_on_empty_tree_space_hide_the_sheet() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	await DragInput.lay_out()
	var sheet: Control = screen.get_node("%Sheet")
	var id: String = game.tree[0]["id"]
	_tap(screen, id)
	assert_true(sheet.visible, "open")
	screen.get_node("%CloseButton").pressed.emit()
	assert_true(not sheet.visible, "Close closes it")
	_tap(screen, id)
	# Left of column 0's first trait: the gap there holds only lines.
	var empty := (screen.get_node("%Canvas") as Control).get_global_rect().position + Vector2(4, 4)
	DragInput.tap(empty)
	assert_true(not sheet.visible, "a tap on empty space closes it")
	screen.free()


func test_a_drag_on_empty_tree_space_keeps_the_sheet_open() -> void:
	var screen := _open_screen(_many_branches())
	await DragInput.lay_out()
	_tap(screen, "root")
	var empty := (screen.get_node("%Canvas") as Control).get_global_rect().position + Vector2(4, 40)
	await DragInput.drag(empty, empty + Vector2(0, -100))
	assert_true(screen.get_node("%Sheet").visible, "still open")
	screen.free()


func test_a_drag_on_the_open_sheet_does_not_scroll_the_tree() -> void:
	var screen := _open_screen(_many_branches())
	await DragInput.lay_out()
	_tap(screen, "root")
	await _slide()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var before := scroll.scroll_vertical
	var on_sheet := (screen.get_node("%Sheet") as Control).get_global_rect().get_center()
	await DragInput.drag(on_sheet, on_sheet + Vector2(0, -100))
	assert_eq(scroll.scroll_vertical, before)
	screen.free()


## Waits until the sheet has ended its slide.
func _slide() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	await DragInput.lay_out()


## A game whose tree is taller than the screen: thirty branches of one trait each.
func _many_branches() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = []
	for index: int in 30:
		var id := "root" if index == 0 else "branch_%d" % index
		(
			game
			. tree
			. append(
				{
					"id": id,
					"name": id.capitalize(),
					"description": "A made-up trait.",
					"kind": "body",
					"tier": 1,
					"after": [],
					"excludes": [],
					"requires": {},
				}
			)
		)
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	return game


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
