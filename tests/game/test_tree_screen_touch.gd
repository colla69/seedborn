## The tree screen under a finger: a drag scrolls the map up and down, a swipe moves a
## page, a tap on a trait lights its path, a tap on empty space clears it.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const GameState := preload("res://src/game/game_state.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")


func test_tapping_a_trait_lights_exactly_its_ancestors_and_descendants() -> void:
	var screen := _open_screen(_branching_game())
	await DragInput.lay_out()
	_tap(screen, "middle")
	var lit: Array[String] = []
	for button: Button in screen.get_node("%Canvas").get_children():
		if screen.is_lit(button.name):
			lit.append(String(button.name))
			assert_eq(button.modulate, Color.WHITE, button.name)
		else:
			assert_eq(button.modulate, TreeScreen.DIM_MODULATE, button.name)
	lit.sort()
	assert_eq(lit, ["left_root", "middle", "middle_tip", "right_root", "second_tip"])
	assert_true(screen.is_lit_line("left_root", "middle"), "a line that leads to it")
	assert_true(screen.is_lit_line("middle", "second_tip"), "a line it opens")
	assert_true(not screen.is_lit_line("left_root", "side"), "a line off the path")
	assert_true(not screen.is_lit_line("side", "second_tip"), "a line into the path")
	# Empty space right of the first trait, in the gap that holds only lines.
	var canvas := (screen.get_node("%Canvas") as Control).get_global_rect()
	DragInput.tap(canvas.position + Vector2(TreeScreen.NODE_SIZE.x + 4, 4))
	for button: Button in screen.get_node("%Canvas").get_children():
		assert_eq(button.modulate, Color.WHITE, "cleared: %s" % button.name)
	assert_true(not screen.is_lit_line("left_root", "middle"), "no line stays bright")
	screen.free()


func test_a_drag_that_starts_on_a_trait_scrolls_and_does_not_open_it() -> void:
	var screen := _open_phone_sized(_wide_and_tall())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var page_scroll := scroll.scroll_horizontal
	var start := _lower_button(screen).get_global_rect().get_center()
	await DragInput.drag(start, start + Vector2(-40, -200))
	assert_eq(scroll.scroll_horizontal, page_scroll, "an upward drag keeps the page")
	assert_eq(scroll.scroll_vertical, 200)
	assert_true(not screen.get_node("%Sheet").visible, "no trait opened")
	screen.free()


func test_a_swipe_on_empty_space_moves_a_page() -> void:
	var screen := _open_phone_sized(_wide_and_tall())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var area := scroll.get_global_rect()
	var start := Vector2(area.end.x - 10, area.position.y + 300)
	var page: int = screen.page()
	await DragInput.drag(start, start + Vector2(-200, 0))
	await Phone.settle()
	assert_eq(screen.page(), page + 1)
	assert_eq(scroll.scroll_vertical, 0)
	screen.free()


func test_a_drag_scrolls_after_a_finger_whose_release_was_lost() -> void:
	var screen := _open_phone_sized(_wide_and_tall())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var start := _lower_button(screen).get_global_rect().get_center()
	await DragInput.press_and_lose(start, 3)
	await DragInput.drag(start, start + Vector2(0, -200), 4)
	assert_eq(scroll.scroll_vertical, 200)
	screen.free()


func test_a_tap_on_a_trait_opens_it() -> void:
	var screen := _open_phone_sized(_wide_and_tall())
	await DragInput.lay_out()
	var button := _lower_button(screen)
	DragInput.tap(button.get_global_rect().get_center())
	assert_true(screen.get_node("%Sheet").visible, "the sheet opens")
	assert_eq(screen.get_node("%Title").text, button.text)
	screen.free()


func test_the_tree_glides_on_after_a_fast_drag() -> void:
	var screen := _open_phone_sized(_wide_and_tall())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var start := _lower_button(screen).get_global_rect().get_center()
	await DragInput.drag(start, start + Vector2(0, -100))
	var drag_scroll: Node = scroll.get_node("DragScroll")
	var last := scroll.scroll_vertical
	for frame: int in 5:
		drag_scroll.glide(DragInput.STEP_SECONDS)
		assert_true(scroll.scroll_vertical > last, "frame %d at %d" % [frame, last])
		last = scroll.scroll_vertical
	screen.free()


func test_the_tree_pans_both_ways() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	assert_true(scroll.get_meta(Phone.PAN_META, false), "marked as a map that pans")
	assert_true(scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "sideways")
	assert_true(scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "up, down")
	screen.free()


## A trait button in the lower half of the scroll area, so the tree can scroll under it.
func _lower_button(screen: Control) -> Button:
	var area := (screen.get_node("%Scroll") as Control).get_global_rect()
	for button: Button in screen.get_node("%Canvas").get_children():
		var center := button.get_global_rect().get_center()
		if center.y > area.get_center().y and area.has_point(center):
			return button
	return null


## A game whose tree is wider and taller than a phone: one seed with twelve branches of
## three tiers after it, so four columns.
func _wide_and_tall() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = [_entry("seed", 0, [])]
	for index: int in 12:
		var root := "root_%d" % index
		game.tree.append(_entry(root, 1, ["seed"]))
		var middle := "middle_%d" % index
		game.tree.append(_entry(middle, 2, [root]))
		game.tree.append(_entry("tip_%d" % index, 3, [middle]))
	game.unlocked = ["seed", "root_0"] as Array[String]
	game.starting_count = 2
	return game


## Two roots lead to middle, which opens two tips. side hangs off one root and leads to
## one of those tips too, and lone stands apart.
func _branching_game() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("left_root", 1, []),
		_entry("right_root", 1, []),
		_entry("lone", 1, []),
		_entry("middle", 2, ["left_root", "right_root"]),
		_entry("side", 2, ["left_root"]),
		_entry("middle_tip", 3, ["middle"]),
		_entry("second_tip", 3, ["middle", "side"]),
		_entry("side_tip", 3, ["side"]),
	]
	game.unlocked = ["left_root"] as Array[String]
	game.starting_count = 1
	return game


func _entry(id: String, tier: int, after: Array) -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"description": "A made-up trait.",
		"kind": "body",
		"tier": tier,
		"after": after,
		"excludes": [],
		"requires": {},
	}


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


## In the root, where DragInput reaches it, but as wide as a phone, so the tree is wider
## than its scroll area.
func _open_phone_sized(game: RefCounted) -> Control:
	var screen := _open_screen(game)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(Phone.SIZE)
	return screen
