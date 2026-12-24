extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")

const TreeScreen := preload("res://src/game/tree_screen.gd")
const TreeCard := preload("res://src/game/tree_card.gd")
const TideBox := preload("res://src/ui/tide_box.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const WideWindow := preload("res://tests/game/wide_window.gd")

## About 48 dp on a typical phone.
const TOUCH_MIN := 88.0
## Lanes closer than this read as one line.
const MIN_LANE_STEP := 5.0
const GAP_MIN := 16.0
## The height of the tree on seed 42 in the layout of #77, which stacked the tiers top to
## bottom. Measured on dev at d0b53ce, 29 Nov 2026.
const OLD_HEIGHT_SEED_42 := 3936.0
## The node height then. Nodes grew to the 88 px a thumb needs on 2 Dec 2026, so the old
## height is scaled by the same share before the two are compared.
const OLD_NODE_HEIGHT := 64.0
## The traits of a tree then. Trees grew to SkillTree.TRAIT_COUNT on 14 Dec 2026, and a
## stacked tree grows with its traits, so the old height is scaled by that share too.
const OLD_TRAIT_COUNT := 50


func test_screen_opens_with_a_node_for_every_trait_for_20_seeds() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		assert_eq(canvas.get_child_count(), game.tree.size(), "seed %d" % seed_value)
		for entry: Dictionary in game.tree:
			var button: Button = canvas.get_node(NodePath(entry["id"]))
			assert_eq(button.text, entry["name"], "the name only")
			assert_true(button.size.x >= TOUCH_MIN and button.size.y >= TOUCH_MIN, entry["id"])
		assert_eq(screen.get_node("%TopBar/%Points").text, "%d EP" % game.evolution_points)
		screen.free()


func test_every_child_stands_right_of_its_parents_for_20_seeds() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		for entry: Dictionary in game.tree:
			var child := (canvas.get_node(NodePath(entry["id"])) as Button).get_rect()
			for parent_id: String in entry.get("after", []):
				if not canvas.has_node(parent_id):
					continue
				var parent := (canvas.get_node(parent_id) as Button).get_rect()
				var label := "seed %d: %s after %s" % [seed_value, entry["id"], parent_id]
				# The seed of life stands in a row above the tier 1 traits.
				if int(entry["tier"]) == 1:
					assert_true(child.position.y >= parent.end.y, label)
					continue
				assert_true(child.position.x > parent.end.x, label)
				# The next column, not one farther.
				assert_true(child.position.x < parent.end.x + parent.size.x, label)
		screen.free()


func test_nodes_keep_16_px_apart_for_20_seeds() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var screen := _open_screen(GameState.new_game(seed_value, seed_value % 2 == 1, false))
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
	# Old tree: goes with its code
	var screen := _open_screen(GameState.new_game(42, true, false))
	var lowest := 0.0
	for button: Button in screen.get_node("%Canvas").get_children():
		lowest = maxf(lowest, button.get_rect().end.y)
	var old_height := OLD_HEIGHT_SEED_42 * TreeScreen.NODE_SIZE.y / OLD_NODE_HEIGHT
	old_height *= float(SkillTree.TRAIT_COUNT) / OLD_TRAIT_COUNT
	assert_true(lowest <= old_height / 2, "%d px" % lowest)
	screen.free()


func test_lines_run_over_no_other_trait_for_20_seeds() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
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


func test_lanes_stay_apart_and_inside_their_gap_for_20_seeds() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		var xs := {}
		for entry: Dictionary in game.tree:
			var id: String = entry["id"]
			var left: float = (canvas.get_node(NodePath(id)) as Button).position.x
			var x: float = screen.lane_x(id)
			var column_left: float = left - screen.column_gap() + TreeScreen.LANE_START
			if left > 0:
				assert_true(x < left and x > column_left, "seed %d: %s at %f" % [seed_value, id, x])
			xs[id] = x
		for a: String in xs:
			for b: String in xs:
				if xs[a] != xs[b]:
					var apart := absf(xs[a] - xs[b])
					assert_true(apart >= MIN_LANE_STEP, "seed %d: %s, %s" % [seed_value, a, b])
		screen.free()


func test_names_are_readable_and_fit_their_card_for_20_seeds() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		var screen := _open_screen(game)
		for button: Button in screen.get_node("%Canvas").get_children():
			var font_size := button.get_theme_font_size("font_size")
			var label := "seed %d: %s" % [seed_value, button.name]
			assert_true(font_size >= TreeCard.NAME_FONT_SIZE, label)
			var width := button.size.x
			assert_true(width <= TreeScreen.NODE_SIZE.x, "%s: %d px wide" % [label, width])
			var font := button.get_theme_font("font")
			var line := font.get_string_size(button.text, 0, -1, font_size).x
			assert_true(line <= TreeCard.TEXT_WIDTH, "%s: %d px on one line" % [label, line])
		screen.free()


## Every name the word lists can make, any material name with any part name, so a new word
## that is too long fails here and not on a rare seed. A name stands on one line.
func test_every_name_the_trait_words_can_make_fits_a_card() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH)
	)
	# Old tree: goes with its code
	var screen := _open_screen(GameState.new_game(1, false, false))
	var button: Button = screen.get_node("%Canvas").get_child(0)
	var font := button.get_theme_font("font")
	var font_size := button.get_theme_font_size("font_size")
	var forms: Array = words["fusions"].duplicate()
	for kind: String in words["parts"]:
		forms.append_array(words["parts"][kind])
	for material: Dictionary in words["materials"]:
		for form: Dictionary in forms:
			for material_name: String in material["names"]:
				for part_name: String in form["names"]:
					var text := "%s %s" % [material_name, part_name]
					var line := font.get_string_size(text, 0, -1, font_size).x
					assert_true(line <= TreeCard.TEXT_WIDTH, "%s: %d px" % [text, line])
	screen.free()


func test_panel_shows_one_checklist_line_per_requirement() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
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
	var details := _needs(screen).split("\n")
	var region_text: String = game.requirements("picky")[1]["text"]
	assert_eq(Array(details), ["√ After one of: Root", "√ %s" % region_text])
	screen.free()


func test_panel_shows_the_trait_conditions_as_icons() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var lit := _entry("lit", 1, [])
	lit["requires"] = {"light": {"min": 0}}
	game.tree.append(lit)
	var screen := _open_screen(game)
	_tap(screen, "lit")
	var details := _needs(screen).split("\n")
	var needs := "Needs %s 0–4" % ConditionIcons.icon("light")
	assert_true(details.has(needs), "%s in %s" % [needs, details])
	screen.free()


func test_unlocking_from_the_screen_unlocks_the_trait() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var id := _first_locked_tier_one(game)
	game.evolution_points = 50
	var screen := _open_screen(game)
	_tap(screen, id)
	var unlock_button: Button = screen.get_node("%UnlockButton")
	assert_true(unlock_button.visible, "enough points")
	var cost: int = game.cost(id)
	var button: Button = screen.get_node("%Canvas").get_node(NodePath(id))
	var locked_fill := (button.get_theme_stylebox("normal") as TideBox).fill
	unlock_button.pressed.emit()
	assert_true(game.unlocked.has(id), id)
	assert_eq(game.evolution_points, 50 - cost)
	assert_eq(screen.get_node("%TopBar/%Points").text, "%d EP" % (50 - cost))
	var fill := (button.get_theme_stylebox("normal") as TideBox).fill
	assert_true(fill != locked_fill, "the node shows it")
	assert_true(not unlock_button.visible, "unlocked once")
	screen.free()


func test_panel_names_the_traits_an_unlock_closes() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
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
	var details := _card_text(screen)
	assert_true(details.contains("Closes while you hold it: Rival B"), details)
	screen.get_node("%UnlockButton").pressed.emit()
	assert_true(screen.get_node("%Canvas/rival_b/Strike").visible, "closed")
	screen.free()


func test_card_of_a_locked_trait_on_seed_42_tells_what_it_does() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var id := _first_locked_tier_one(game)
	var screen := _open_screen(game)
	_tap(screen, id)
	var note: Label = screen.get_node("%Body").get_child(0)
	assert_eq(note.text, screen._entries[id]["description"], "the journal note first")
	var details := _card_text(screen)
	assert_true(not details.contains("Leads to"), details)
	var font := screen.get_theme_default_font()
	for character: String in details.replace("\n", ""):
		assert_true(font.has_char(character.unicode_at(0)), "the font draws %s" % character)
	screen.free()


func test_card_names_the_lands_a_trait_thrives_in_without_numbers() -> void:
	# Old tree: goes with its code
	var game := FitTraits.level_lands(GameState.new_game(42, true, false))
	game.events = []
	game.tree = [_entry("root", 1, []), _entry("better", 1, []), _entry("rival_a", 2, ["rival_b"])]
	game.tree.append(_entry("rival_b", 3, ["rival_a"]))
	game.tree[0]["stats"] = FitTraits.at(floori(GameState.FIT_MAX / 2.0))["stats"]
	game.tree[1]["stats"] = {FitTraits.CARRIER: floori(GameState.FIT_REFERENCE / 4.0)}
	game.tree[3]["after"] = ["rival_a"]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	game.populations = {0: 10}
	var screen := _open_screen(game)
	_tap(screen, "better")
	var details := _card_text(screen)
	var land: String = game.biome_name(game.region_map.regions[0]["biome"])
	assert_true(details.contains("Thrives in %s" % land), details)
	assert_true(not details.contains("%"), details)
	_tap(screen, "rival_a")
	details = _card_text(screen)
	assert_true(not details.contains("Thrives in"), "nothing changes: %s" % details)
	assert_true(not details.contains("Leads to"), details)
	assert_true(details.contains("Closes while you hold it: Rival B"), details)
	screen.free()


func test_panel_of_a_closed_trait_tells_nothing_it_would_give() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.tree = [_entry("root", 1, []), _entry("rival_a", 2, ["rival_b"])]
	game.tree.append(_entry("rival_b", 2, ["rival_a"]))
	game.unlocked = ["root", "rival_a"] as Array[String]
	game.starting_count = 2
	var screen := _open_screen(game)
	_tap(screen, "rival_b")
	var details := _card_text(screen)
	assert_true(details.contains("Closed by Rival A"), details)
	assert_true(not details.contains("Closes while you hold it:"), details)
	screen.free()


func test_back_returns_to_the_same_game_at_the_same_turn() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.end_turn()
	game.end_turn()
	var id := _first_locked_tier_one(game)
	game.evolution_points = 50
	# In the root window, since the map takes the place of the tree in its parent.
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	root.add_child(screen)
	_tap(screen, id)
	screen.get_node("%UnlockButton").pressed.emit()
	screen.get_node("%BackButton").pressed.emit()
	var map: Control = root.get_node("MapScreen")
	assert_eq(
		map.get_node("%TopBar/%Turn").text, "Year %s" % GameState.grouped(2 * GameState.SKIP_YEARS)
	)
	assert_eq(map.get_node("%TopBar/%Points").text, "%d EP" % game.evolution_points)
	map.get_node("%EvolveButton").pressed.emit()
	var again: Control = map.shown_screen()
	assert_true(again is TreeScreen, "Evolve opens the tree")
	assert_true(again.get_node("%Canvas").has_node(NodePath(id)), id)
	assert_true(game.unlocked.has(id), id)
	# The map frees the tree it holds.
	for node: Node in [screen, map]:
		node.free()


func test_each_node_state_has_its_own_text_look() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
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
		var style := button.get_theme_stylebox("normal") as TideBox
		looks[[style.fill, style.line, struck]] = id
	assert_eq(looks.size(), 4, "four looks: %s" % [looks])
	assert_eq(game.node_state("rival_a"), GameState.NodeState.UNLOCKED)
	assert_eq(game.node_state("open_child"), GameState.NodeState.CAN_UNLOCK)
	assert_eq(game.node_state("far_child"), GameState.NodeState.LOCKED)
	assert_eq(game.node_state("rival_b"), GameState.NodeState.CLOSED)
	assert_true(screen.get_node("%Canvas/rival_b/Strike").visible, "closed is struck through")
	assert_true(not screen.get_node("%Canvas/far_child/Strike").visible, "locked is not")
	screen.free()


func test_the_round_or_and_plus_marks_are_gone() -> void:
	# Old tree: goes with its code
	var screen := _open_screen(GameState.new_game(42, true, false))
	assert_true(not screen.get_node("%Canvas").has_node("Pairs"), "no layer of marks")
	assert_true(not screen.has_method("or_mark_center"), "no or mark")
	assert_true(not screen.has_method("fusion_mark_center"), "no plus mark")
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


func _card_text(screen: Control) -> String:
	return screen.get_node("%SheetColumn").all_text()


## The needs on the card as BBCode, with the condition icons.
func _needs(screen: Control) -> String:
	return (screen.get_node("%Body/Needs") as RichTextLabel).text


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	return WideWindow.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
