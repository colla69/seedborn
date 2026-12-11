extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")

const TreeScreen := preload("res://src/game/tree_screen.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

## About 48 dp on a typical phone.
const TOUCH_MIN := 88.0
## The theme's SmallButton size, which the owner set on 2 Dec 2026.
const MIN_FONT_SIZE := 19
## Lanes closer than this read as one line.
const MIN_LANE_STEP := 5.0
const GAP_MIN := 16.0
## The height of the tree on seed 42 in the layout of #77, which stacked the tiers top to
## bottom. Measured on dev at d0b53ce, 29 Nov 2026.
const OLD_HEIGHT_SEED_42 := 3936.0
## The node height then. Nodes grew to the 88 px a thumb needs on 2 Dec 2026, so the old
## height is scaled by the same share before the two are compared.
const OLD_NODE_HEIGHT := 64.0


func test_screen_opens_with_a_node_for_every_trait_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		assert_eq(canvas.get_child_count(), game.tree.size(), "seed %d" % seed_value)
		for entry: Dictionary in game.tree:
			var button: Button = canvas.get_node(NodePath(entry["id"]))
			assert_eq(button.text, entry["name"], "the name only")
			assert_true(button.size.x >= TOUCH_MIN and button.size.y >= TOUCH_MIN, entry["id"])
		assert_eq(screen.get_node("%Points").text, "%d EP" % game.evolution_points)
		screen.free()


func test_every_child_stands_right_of_its_parents_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		for entry: Dictionary in game.tree:
			var child := (canvas.get_node(NodePath(entry["id"])) as Button).get_rect()
			for parent_id: String in entry.get("after", []):
				if not canvas.has_node(parent_id):
					continue
				var parent := (canvas.get_node(parent_id) as Button).get_rect()
				var label := "seed %d: %s after %s" % [seed_value, entry["id"], parent_id]
				assert_true(child.position.x > parent.end.x, label)
				# The next column, not one farther.
				assert_true(child.position.x < parent.end.x + parent.size.x, label)
		screen.free()


func test_nodes_keep_16_px_apart_for_20_seeds() -> void:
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


func test_the_tree_on_seed_42_takes_at_most_half_the_old_height() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var lowest := 0.0
	for button: Button in screen.get_node("%Canvas").get_children():
		lowest = maxf(lowest, button.get_rect().end.y)
	var old_height := OLD_HEIGHT_SEED_42 * TreeScreen.NODE_SIZE.y / OLD_NODE_HEIGHT
	assert_true(lowest <= old_height / 2, "%d px" % lowest)
	screen.free()


func test_lines_run_over_no_other_trait_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		for entry: Dictionary in game.tree:
			for parent_id: String in entry.get("after", []):
				if not canvas.has_node(parent_id):
					continue
				var points := Array(screen.parent_line(parent_id, entry["id"]))
				var label := "seed %d: %s to %s" % [seed_value, parent_id, entry["id"]]
				_expect_clear_of_traits(canvas, points, [parent_id, entry["id"]], label)
		screen.free()


func test_lanes_stay_apart_and_clear_of_the_or_line_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		var xs := {}
		for entry: Dictionary in game.tree:
			var id: String = entry["id"]
			var left: float = (canvas.get_node(NodePath(id)) as Button).position.x
			var x: float = screen.lane_x(id)
			# The dashed line of a pair in the column to the left runs down this gap too.
			var pair_line := (
				left
				- TreeScreen.COLUMN_GAP
				+ TreeScreen.PAIR_SIDE_OFFSET
				+ TreeScreen.EXCLUSIVE_WIDTH
			)
			if left > 0:
				assert_true(x < left and x > pair_line, "seed %d: %s at %f" % [seed_value, id, x])
			xs[id] = x
		for a: String in xs:
			for b: String in xs:
				if xs[a] != xs[b]:
					var apart := absf(xs[a] - xs[b])
					assert_true(apart >= MIN_LANE_STEP, "seed %d: %s, %s" % [seed_value, a, b])
		screen.free()


func test_or_lines_run_over_no_other_trait_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		for entry: Dictionary in game.tree:
			for other_id: String in entry.get("excludes", []):
				if not canvas.has_node(other_id):
					continue
				var points: Array = screen.exclusive_pair_line(entry["id"], other_id)
				var label := "seed %d: %s or %s" % [seed_value, entry["id"], other_id]
				_expect_clear_of_traits(canvas, points, [entry["id"], other_id], label)
		screen.free()


func test_names_are_readable_and_fit_their_node_for_20_seeds() -> void:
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
			for word: String in button.text.split(" "):
				assert_true(font.get_string_size(word, 0, -1, font_size).x <= room, label)
			var text_height := (
				font
				. get_multiline_string_size(
					button.text, HORIZONTAL_ALIGNMENT_CENTER, room, font_size
				)
				. y
			)
			var name_room := button.size.y - TreeScreen.STATS_ROOM
			assert_true(text_height <= name_room, "%s: %d px high" % [label, text_height])
		screen.free()


## Every name the word lists can make, any material name with any part name, so a new word
## that is too long fails here and not on a rare seed.
func test_every_name_the_trait_words_can_make_fits_a_node() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH)
	)
	var screen := _open_screen(GameState.new_game(1, false))
	var button: Button = screen.get_node("%Canvas").get_child(0)
	var font := ThemeDB.fallback_font
	var font_size := button.get_theme_font_size("font_size")
	var room := button.size.x - 2 * button.get_theme_stylebox("normal").content_margin_left
	for material: Dictionary in words["materials"]:
		for kind: String in words["parts"]:
			for part: Dictionary in words["parts"][kind]:
				for material_name: String in material["names"]:
					for part_name: String in part["names"]:
						var text := "%s %s" % [material_name, part_name]
						for word: String in text.split(" "):
							assert_true(
								font.get_string_size(word, 0, -1, font_size).x <= room, text
							)
						var height := (
							font
							. get_multiline_string_size(
								text, HORIZONTAL_ALIGNMENT_CENTER, room, font_size
							)
							. y
						)
						var name_room := button.size.y - TreeScreen.STATS_ROOM
						assert_true(height <= name_room, "%s: %d px high" % [text, height])
	screen.free()


func test_tapping_a_node_shows_its_cause_and_cost() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = 0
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


func test_panel_shows_the_trait_conditions_as_icons() -> void:
	var game := GameState.new_game(42, true)
	var lit := _entry("lit", 1, [])
	lit["requires"] = {"light": {"min": 0}}
	game.tree.append(lit)
	var screen := _open_screen(game)
	_tap(screen, "lit")
	var details: PackedStringArray = screen.get_node("%Details").text.split("\n")
	var needs := "Needs %s 0–4" % ConditionIcons.icon("light")
	assert_true(details.has(needs), "%s in %s" % [needs, details])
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
	var button: Button = screen.get_node("%Canvas").get_node(NodePath(id))
	var locked_color := button.get_theme_color("font_color")
	unlock_button.pressed.emit()
	assert_true(game.unlocked.has(id), id)
	assert_eq(game.evolution_points, 50 - cost)
	assert_eq(screen.get_node("%Points").text, "%d EP" % (50 - cost))
	assert_true(button.get_theme_color("font_color") != locked_color, "the node shows it")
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
	assert_true(details.contains("Closes for good: Rival B."), details)
	screen.get_node("%UnlockButton").pressed.emit()
	assert_true(screen.get_node("%Canvas/rival_b/Strike").visible, "closed")
	screen.free()


func test_panel_of_a_locked_trait_on_seed_42_tells_what_it_is_worth() -> void:
	var game := GameState.new_game(42, true)
	var id := _first_locked_tier_one(game)
	var screen := _open_screen(game)
	_tap(screen, id)
	var details: String = screen.get_node("%Details").text
	var fitting: Array[int] = TraitWorth.regions_fitting(game, id)
	var near := fitting.filter(
		func(region_id: int) -> bool: return TraitWorth.is_near(game, region_id)
	)
	var fits_line := "Fits %d regions, %d next to you." % [fitting.size(), near.size()]
	assert_true(details.contains(fits_line), details)
	var lines := details.split("\n")
	assert_eq(lines[1], TraitStats.label(screen._entries[id][TraitStats.FIELD]))
	assert_eq(lines[2], screen._entries[id]["description"])
	assert_eq(lines[3], fits_line, "under the description")
	var opening: Array[String] = TraitWorth.opens(game, id)
	if not opening.is_empty():
		assert_true(details.contains("Opens: %s." % ", ".join(opening)), details)
	var font := screen.get_theme_default_font()
	for character: String in details.replace("\n", ""):
		assert_true(font.has_char(character.unicode_at(0)), "the font draws %s" % character)
	screen.free()


func test_panel_shows_the_fit_change_of_the_held_regions_at_most_three() -> void:
	var game := FitTraits.level_lands(GameState.new_game(42, true))
	game.events = []
	game.tree = [_entry("root", 1, []), _entry("never", 1, []), _entry("rival_a", 2, ["rival_b"])]
	game.tree.append(_entry("rival_b", 3, ["rival_a"]))
	game.tree[0]["stats"] = FitTraits.full()["stats"]
	# Half of the root's fit taken away.
	game.tree[1]["stats"] = {FitTraits.CARRIER: -floori(GameState.FIT_REFERENCE / 2.0)}
	game.tree[3]["after"] = ["rival_a"]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	game.populations = {}
	for region_id: int in 4:
		game.populations[region_id] = 10
	var screen := _open_screen(game)
	_tap(screen, "never")
	var details: String = screen.get_node("%Details").text
	var lines := Array(details.split("\n")).filter(
		func(each: String) -> bool: return each.begins_with("Where you live: ")
	)
	assert_eq(lines.size(), 1, details)
	var line: String = lines[0] if lines.size() == 1 else ""
	assert_eq(line.count("100% to 50%"), 3, line)
	var font := screen.get_theme_default_font()
	for character: String in line:
		assert_true(font.has_char(character.unicode_at(0)), "the font draws %s" % character)
	_tap(screen, "rival_a")
	details = screen.get_node("%Details").text
	assert_true(not details.contains("Where you live"), "nothing changes: %s" % details)
	assert_true(details.contains("Opens: Rival B."), details)
	assert_true(details.contains("Closes for good: Rival B."), details)
	screen.free()


func test_panel_of_a_closed_trait_tells_nothing_it_would_give() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [_entry("root", 1, []), _entry("rival_a", 2, ["rival_b"])]
	game.tree.append(_entry("rival_b", 2, ["rival_a"]))
	game.unlocked = ["root", "rival_a"] as Array[String]
	game.starting_count = 2
	var screen := _open_screen(game)
	_tap(screen, "rival_b")
	var details: String = screen.get_node("%Details").text
	assert_true(details.contains("Closed for good by Rival A"), details)
	assert_true(not details.contains("Fits "), details)
	assert_true(not details.contains("Closes for good:"), details)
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
	assert_eq(map.get_node("%Turn").text, "Year %s" % GameState.grouped(2 * GameState.SKIP_YEARS))
	assert_eq(map.get_node("%Points").text, "%d EP" % game.evolution_points)
	map.get_node("%EvolveButton").pressed.emit()
	var again: Control = root.get_node("TreeScreen")
	assert_true(again.get_node("%Canvas").has_node(NodePath(id)), id)
	assert_true(game.unlocked.has(id), id)
	for node: Node in [screen, map, again]:
		node.free()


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


## Each segment between the points stays off every trait but the two it joins.
func _expect_clear_of_traits(canvas: Control, points: Array, ends: Array, label: String) -> void:
	for index: int in points.size() - 1:
		var segment := Rect2(points[index], Vector2.ZERO).expand(points[index + 1])
		for button: Button in canvas.get_children():
			if String(button.name) in ends:
				continue
			# Shrunk, so a segment along a trait's edge does not count.
			var inside := button.get_rect().grow(-1)
			assert_true(not inside.intersects(segment, true), "%s over %s" % [label, button.name])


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
