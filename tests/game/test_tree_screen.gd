extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")

const TreeScreen := preload("res://src/game/tree_screen.gd")

const TOUCH_MIN := 48.0
const MIN_FONT_SIZE := 20
## Lanes closer than this read as one line.
const MIN_LANE_STEP := 5.0
const GAP_MIN := 24.0


func test_screen_opens_with_a_node_for_every_trait_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		assert_eq(canvas.get_child_count(), game.tree.size(), "seed %d" % seed_value)
		for entry: Dictionary in game.tree:
			var button: Button = canvas.get_node(NodePath(entry["id"]))
			assert_true(button.text.begins_with(entry["name"]), button.text)
			assert_true(button.size.x >= TOUCH_MIN and button.size.y >= TOUCH_MIN, entry["id"])
		assert_eq(screen.get_node("%Points").text, "%d EP" % game.evolution_points)
		screen.free()


func test_tiers_go_from_top_to_bottom_in_each_branch() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var canvas: Control = screen.get_node("%Canvas")
	for levels: Array in TreeLayout.branches(game.tree):
		for upper: int in range(levels.size() - 1):
			var lowest := -1.0
			for id: String in levels[upper]:
				lowest = maxf(lowest, (canvas.get_node(NodePath(id)) as Button).position.y)
			for id: String in levels[upper + 1]:
				var y: float = (canvas.get_node(NodePath(id)) as Button).position.y
				assert_true(y > lowest, id)
	screen.free()


func test_tapping_a_node_shows_its_cause_and_cost() -> void:
	var game := GameState.new_game(42, true)
	var id := _first_locked_tier_one(game)
	var screen := _open_screen(game)
	_tap(screen, id)
	var details: String = screen.get_node("%Details").text
	var cost_line := "Costs %d evolution points (you have 0)" % game.cost(id)
	assert_true(details.contains(cost_line), details)
	assert_true(not screen.get_node("%UnlockButton").visible, "no points, no Unlock")
	screen.free()


func test_panel_shows_one_checklist_line_per_requirement() -> void:
	var game := GameState.new_game(42, true)
	var home_biome: String = game.region_map.regions[0]["biome"]
	var picky := _entry("picky", 2, [])
	picky["needs_region"] = [home_biome]
	game.tree = [_entry("root", 1, []), picky]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	game.populations = {0: 10}
	game.evolution_points = 3
	var screen := _open_screen(game)
	_tap(screen, "picky")
	var details: PackedStringArray = screen.get_node("%Details").text.split("\n")
	var region_text: String = game.requirements("picky")[1]["text"]
	for line: String in [
		"√ After one of: Root",
		"√ %s" % region_text,
		"× Costs 10 evolution points (you have 3)",
	]:
		assert_true(details.has(line), "%s in %s" % [line, details])
	screen.free()


func test_unlocking_from_the_screen_unlocks_the_trait() -> void:
	var game := GameState.new_game(42, true)
	var id := _first_locked_tier_one(game)
	game.evolution_points = 50
	var screen := _open_screen(game)
	_tap(screen, id)
	var unlock_button: Button = screen.get_node("%UnlockButton")
	assert_true(unlock_button.visible, "enough points")
	var cost: int = game.cost(id)
	unlock_button.pressed.emit()
	assert_true(game.unlocked.has(id), id)
	assert_eq(game.evolution_points, 50 - cost)
	assert_eq(screen.get_node("%Points").text, "%d EP" % (50 - cost))
	var button: Button = screen.get_node("%Canvas").get_node(NodePath(id))
	assert_true(button.text.ends_with("Unlocked"), button.text)
	assert_true(not unlock_button.visible, "unlocked once")
	screen.free()


func test_panel_names_the_traits_an_unlock_closes() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("root", 1, []),
		_entry("rival_a", 2, ["rival_b"]),
		_entry("rival_b", 2, ["rival_a"]),
	]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	game.evolution_points = 50
	var screen := _open_screen(game)
	_tap(screen, "rival_a")
	var details: String = screen.get_node("%Details").text
	assert_true(details.contains("closes for good: Rival B."), details)
	screen.get_node("%UnlockButton").pressed.emit()
	var closed: Button = screen.get_node("%Canvas").get_node("rival_b")
	assert_true(closed.text.ends_with("Closed"), closed.text)
	screen.free()


func test_back_returns_to_the_same_game_at_the_same_turn() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	game.end_turn()
	var id := _first_locked_tier_one(game)
	game.evolution_points = 50
	var screen := _open_screen(game)
	_tap(screen, id)
	screen.get_node("%UnlockButton").pressed.emit()
	screen.get_node("%BackButton").pressed.emit()
	var map: Control = root.get_node("MapScreen")
	assert_eq(map.get_node("%Turn").text, "Turn 3")
	assert_eq(map.get_node("%Points").text, "%d EP" % game.evolution_points)
	map.get_node("%EvolveButton").pressed.emit()
	var again: Control = root.get_node("TreeScreen")
	var button: Button = again.get_node("%Canvas").get_node(NodePath(id))
	assert_true(button.text.ends_with("Unlocked"), button.text)
	for node: Node in [screen, map, again]:
		node.free()


func test_a_drag_that_starts_on_a_trait_scrolls_and_does_not_open_it() -> void:
	var screen := _open_screen(_one_tall_column())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var start := _lower_button(screen).get_global_rect().get_center()
	await DragInput.drag(start, start + Vector2(0, -200))
	assert_eq(scroll.scroll_vertical, 200)
	assert_true(not screen.get_node("%Sheet").visible, "no trait opened")
	screen.free()


func test_a_drag_scrolls_after_a_finger_whose_release_was_lost() -> void:
	var screen := _open_screen(_one_tall_column())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var start := _lower_button(screen).get_global_rect().get_center()
	await DragInput.press_and_lose(start, 3)
	await DragInput.drag(start, start + Vector2(0, -200), 4)
	assert_eq(scroll.scroll_vertical, 200)
	screen.free()


func test_a_tap_on_a_trait_opens_it() -> void:
	var screen := _open_screen(_one_tall_column())
	await DragInput.lay_out()
	var button := _lower_button(screen)
	DragInput.tap(button.get_global_rect().get_center())
	assert_true(screen.get_node("%Sheet").visible, "the sheet opens")
	assert_true(screen.get_node("%Details").text.begins_with(button.text.get_slice("\n", 0)))
	screen.free()


func test_the_tree_glides_on_after_a_fast_drag() -> void:
	var screen := _open_screen(_one_tall_column())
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


func test_nodes_keep_24_px_apart_for_20_seeds() -> void:
	for seed_value: int in 20:
		var screen := _open_screen(GameState.new_game(seed_value, seed_value % 2 == 1))
		var buttons: Array[Node] = screen.get_node("%Canvas").get_children()
		for first: int in buttons.size():
			for second: int in range(first + 1, buttons.size()):
				var near := (buttons[first] as Button).get_rect().grow(GAP_MIN - 0.5)
				var label := (
					"seed %d: %s, %s" % [seed_value, buttons[first].name, buttons[second].name]
				)
				assert_true(not near.intersects((buttons[second] as Button).get_rect()), label)
		screen.free()


func test_side_lines_stay_apart_in_the_gap_left_of_their_column_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		var lanes := TreeLayout.side_lanes(game.tree, TreeLayout.arrange(game.tree))
		for id: String in lanes:
			var left: float = (canvas.get_node(id) as Button).position.x
			var neighbour_end := 0.0
			for button: Button in canvas.get_children():
				if button.position.x < left:
					neighbour_end = maxf(neighbour_end, button.get_rect().end.x)
			var x: float = screen.side_line_x(id)
			# The dashed line of a pair in the column to the left runs down this gap too.
			var pair_line := (
				neighbour_end + TreeScreen.PAIR_SIDE_OFFSET + TreeScreen.EXCLUSIVE_WIDTH
			)
			assert_true(x < left and x >= pair_line, "seed %d: %s at %f" % [seed_value, id, x])
			for other: String in lanes:
				var same_column: bool = is_equal_approx(
					(canvas.get_node(other) as Button).position.x, left
				)
				if same_column and lanes[other] != lanes[id]:
					var apart := absf(x - screen.side_line_x(other))
					assert_true(apart >= MIN_LANE_STEP, "seed %d: %s, %s" % [seed_value, id, other])
		screen.free()


func test_or_lines_run_over_no_other_trait_and_stay_in_the_tree_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		for entry: Dictionary in game.tree:
			for other_id: String in entry.get("excludes", []):
				if not canvas.has_node(other_id):
					continue
				var points: Array[Vector2] = screen.exclusive_pair_line(entry["id"], other_id)
				var label := "seed %d: %s or %s" % [seed_value, entry["id"], other_id]
				for point: Vector2 in points:
					var reach := point.x + TreeScreen.OR_RADIUS + TreeScreen.EXCLUSIVE_WIDTH
					assert_true(reach <= TreeScreen.TREE_WIDTH, label)
				for index: int in points.size() - 1:
					var segment := Rect2(points[index], Vector2.ZERO).expand(points[index + 1])
					for button: Button in canvas.get_children():
						if String(button.name) in [entry["id"], other_id]:
							continue
						# Shrunk, so a segment along a trait's edge does not count.
						var inside := button.get_rect().grow(-1)
						assert_true(
							not inside.intersects(segment, true),
							"%s over %s" % [label, button.name]
						)
		screen.free()


func test_an_or_line_two_columns_and_a_row_apart_goes_round_the_trait_between() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("root", 1, []),
		_entry("left", 2, ["deep"]),
		_entry("middle", 2, []),
		_entry("right", 2, []),
		_entry("deep", 3, ["left"]),
	]
	game.tree[4]["after"] = ["right"]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	var screen := _open_screen(game)
	var middle := (screen.get_node("%Canvas/middle") as Button).get_rect().grow(-1)
	var points: Array[Vector2] = screen.exclusive_pair_line("left", "deep")
	for index: int in points.size() - 1:
		var segment := Rect2(points[index], Vector2.ZERO).expand(points[index + 1])
		assert_true(not middle.intersects(segment, true), "over middle: %s" % [points])
	screen.free()


func test_an_or_line_crosses_in_a_row_gap_when_the_middle_column_is_full() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("root", 1, []),
		_entry("left", 2, []),
		_entry("middle", 2, []),
		_entry("right", 2, ["left_child"]),
		_entry("left_child", 3, ["right"]),
		_entry("middle_child", 3, []),
	]
	game.tree[4]["after"] = ["left"]
	game.tree[5]["after"] = ["middle"]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	var screen := _open_screen(game)
	var canvas: Control = screen.get_node("%Canvas")
	var columns := {}
	for id: String in ["left_child", "middle", "middle_child", "right"]:
		columns[id] = roundi((canvas.get_node(id) as Button).position.x)
	assert_eq(columns["middle"], columns["middle_child"], "a trait between them on both rows")
	assert_true(absi(columns["right"] - columns["left_child"]) > 0, "two columns apart")
	var points: Array[Vector2] = screen.exclusive_pair_line("left_child", "right")
	for id: String in ["middle", "middle_child"]:
		var inside := (canvas.get_node(id) as Button).get_rect().grow(-1)
		for index: int in points.size() - 1:
			var segment := Rect2(points[index], Vector2.ZERO).expand(points[index + 1])
			assert_true(not inside.intersects(segment, true), "over %s: %s" % [id, points])
	screen.free()


func test_node_text_is_readable_and_the_state_fits_one_line_for_20_seeds() -> void:
	var font := ThemeDB.fallback_font
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		for button: Button in screen.get_node("%Canvas").get_children():
			var font_size := button.get_theme_font_size("font_size")
			var label := "seed %d: %s" % [seed_value, button.name]
			assert_true(font_size >= MIN_FONT_SIZE, label)
			var padding := button.get_theme_stylebox("normal").content_margin_left
			var room := button.size.x - 2 * padding
			var state_line := "Locked: 99 EP"
			assert_true(font.get_string_size(state_line, 0, -1, font_size).x <= room, label)
			for word: String in button.text.get_slice("\n", 0).split(" "):
				assert_true(font.get_string_size(word, 0, -1, font_size).x <= room, label)
		screen.free()


func test_narrow_nodes_take_their_font_size_from_the_theme() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("root", 1, []),
		_entry("left", 2, []),
		_entry("middle", 2, []),
		_entry("right", 2, []),
	]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	var screen := _open_screen(game)
	var narrow_size: int = screen.theme.get_font_size("font_size", &"NarrowButton")
	for button: Button in screen.get_node("%Canvas").get_children():
		assert_true(button.size.x < 208, "narrow: %s" % button.name)
		assert_true(not button.has_theme_font_size_override("font_size"), button.name)
		assert_eq(button.get_theme_font_size("font_size"), narrow_size, button.name)
	screen.free()


func test_each_node_state_has_its_own_text_look() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("root", 1, []),
		_entry("open_child", 2, []),
		_entry("rival_a", 2, ["rival_b"]),
		_entry("rival_b", 2, ["rival_a"]),
		_entry("far_child", 3, []),
	]
	game.tree[4]["after"] = ["open_child"]
	game.unlocked = ["root", "rival_a"] as Array[String]
	game.starting_count = 2
	game.evolution_points = 50
	var screen := _open_screen(game)
	var looks := {}
	for id: String in ["rival_a", "open_child", "far_child", "rival_b"]:
		var button: Button = screen.get_node("%Canvas").get_node(id)
		var struck: bool = button.get_node("Strike").visible
		looks[[button.get_theme_color("font_color"), struck]] = id
	assert_eq(looks.size(), 4, "four looks: %s" % [looks])
	assert_eq(game.node_state("rival_a"), GameState.NodeState.UNLOCKED)
	assert_eq(game.node_state("open_child"), GameState.NodeState.CAN_UNLOCK)
	assert_eq(game.node_state("far_child"), GameState.NodeState.LOCKED)
	assert_eq(game.node_state("rival_b"), GameState.NodeState.CLOSED)
	assert_true(screen.get_node("%Canvas/rival_b/Strike").visible, "closed is struck through")
	assert_true(not screen.get_node("%Canvas/far_child/Strike").visible, "locked is not")
	screen.free()


func test_exclusive_pairs_are_drawn_above_the_traits() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var canvas: Control = screen.get_node("%Canvas")
	var last: Node = canvas.get_child(canvas.get_child_count(true) - 1, true)
	assert_eq(String(last.name), "Pairs")
	screen.free()


## A trait button in the lower half of the scroll area, so the tree can scroll under it.
func _lower_button(screen: Control) -> Button:
	var area := (screen.get_node("%Scroll") as Control).get_global_rect()
	for button: Button in screen.get_node("%Canvas").get_children():
		var center := button.get_global_rect().get_center()
		if center.y > area.get_center().y and area.has_point(center):
			return button
	return null


## A game whose tree has more traits than the screen shows: thirty branches of one trait
## each, in ten rows.
func _one_tall_column() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = [_entry("root", 1, [])]
	for index: int in 29:
		game.tree.append(_entry("branch_%d" % index, 1, []))
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	return game


func _entry(id: String, tier: int, excludes: Array) -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"description": "A made-up trait.",
		"kind": "body",
		"tier": tier,
		"after": [] if tier == 1 else ["root"],
		"excludes": excludes,
		"requires": {},
	}


func _first_locked_tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and not game.unlocked.has(entry["id"]):
			return entry["id"]
	return ""


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
