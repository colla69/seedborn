extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")

const TOUCH_MIN := 48.0
const GAP_MIN := 24.0
const START_TEXT := "Tap a trait to see what it does and what it costs."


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


func test_tiers_go_from_top_to_bottom() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var canvas: Control = screen.get_node("%Canvas")
	var lowest_of_tier := {}
	var highest_of_tier := {}
	for entry: Dictionary in game.tree:
		var tier := int(entry["tier"])
		var y: float = (canvas.get_node(NodePath(entry["id"])) as Button).position.y
		lowest_of_tier[tier] = maxf(lowest_of_tier.get(tier, y), y)
		highest_of_tier[tier] = minf(highest_of_tier.get(tier, y), y)
	for tier: int in [2, 3]:
		if highest_of_tier.has(tier) and lowest_of_tier.has(tier - 1):
			assert_true(highest_of_tier[tier] > lowest_of_tier[tier - 1], "tier %d" % tier)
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
	var screen := _open_screen(_one_tall_branch())
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var start := _lower_button(screen).get_global_rect().get_center()
	await DragInput.drag(start, start + Vector2(0, -200))
	assert_eq(scroll.scroll_vertical, 200)
	assert_eq(screen.get_node("%Details").text, START_TEXT, "no trait opened")
	screen.free()


func test_a_tap_on_a_trait_opens_it() -> void:
	var screen := _open_screen(_one_tall_branch())
	await DragInput.lay_out()
	var button := _lower_button(screen)
	DragInput.tap(button.get_global_rect().get_center())
	assert_true(screen.get_node("%Details").text.begins_with(button.text.get_slice("\n", 0)))
	assert_eq(screen.get_node("%Scroll").scroll_vertical, 0)
	screen.free()


func test_the_tree_glides_on_after_a_fast_drag() -> void:
	var screen := _open_screen(_one_tall_branch())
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


func test_a_wide_tree_scrolls_sideways() -> void:
	var screen := _open_screen(GameState.new_game(39, false))
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var canvas: Control = screen.get_node("%Canvas")
	assert_true(canvas.size.x > scroll.size.x, "the tree is wider than the screen")
	var start := scroll.get_global_rect().get_center()
	await DragInput.drag(start, start + Vector2(-200, 0))
	assert_eq(scroll.scroll_horizontal, 200)
	screen.free()


## A trait button in the lower half of the scroll area, so the tree can scroll under it.
func _lower_button(screen: Control) -> Button:
	var area := (screen.get_node("%Scroll") as Control).get_global_rect()
	for button: Button in screen.get_node("%Canvas").get_children():
		var center := button.get_global_rect().get_center()
		if center.y > area.get_center().y and area.has_point(center):
			return button
	return null


## A game whose tree is one column with more traits than the screen shows.
func _one_tall_branch() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = [_entry("root", 1, [])]
	for index: int in 10:
		game.tree.append(_entry("child_%d" % index, 2, []))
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
