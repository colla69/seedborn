extends "res://tests/test_case.gd"

## How the tree draws the forms of evolution: the five tiers and the Spark of Mind in
## columns, the two lines of a fusion, and reshaped parts.

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")
const GameState := preload("res://src/game/game_state.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


func test_a_tier_5_trait_stands_in_column_5() -> void:
	var tree: Array = [_entry("root", 0, [])]
	var parent := "root"
	for tier: int in range(1, TraitCatalog.SPARK_TIER + 1):
		var id := "tier_%d" % tier
		tree.append(_entry(id, tier, [parent]))
		parent = id
	var cells := TreeLayout.arrange(tree)
	assert_eq((cells["tier_5"] as Vector2i).x, 5)
	assert_eq((cells["tier_6"] as Vector2i).x, TraitCatalog.SPARK_TIER)


## The lines from every tier 5 trait of a real tree to the Spark of Mind, alone in its
## column, meet in one line along its lane.
func test_the_lines_into_the_spark_of_mind_run_as_one() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var spark: Dictionary = game.tree[-1]
	assert_eq(spark["id"], TraitCatalog.SPARK_ID)
	assert_eq((screen._cells[spark["id"]] as Vector2i).x, TraitCatalog.SPARK_TIER)
	var spark_column: Array = screen._cells.values().filter(
		func(cell: Vector2i) -> bool: return cell.x == TraitCatalog.SPARK_TIER
	)
	assert_eq(spark_column.size(), 1, "the Spark stands alone in its column")
	var lane: float = screen.lane_x(spark["id"])
	for parent_id: String in spark["after"]:
		var points: PackedVector2Array = screen.parent_line(parent_id, spark["id"])
		assert_true(points.size() == 2 or is_equal_approx(points[1].x, lane), parent_id)
	screen.free()


func test_a_tier_without_traits_takes_no_column() -> void:
	var tree: Array = [_entry("root", 0, []), _entry("low", 1, ["root"])]
	tree.append(_entry("high", 3, ["low"]))
	var cells := TreeLayout.arrange(tree)
	assert_eq((cells["high"] as Vector2i).x, 2)


func test_a_fusion_gets_a_line_from_each_parent_in_its_colour() -> void:
	var game := _game_with(
		[
			_entry("root", 0, []),
			_entry("fin", 1, ["root"]),
			_entry("eye", 1, ["root"], "sense"),
			_fusion("seeing_fin", 2, ["fin", "eye"]),
		]
	)
	var screen := _open_screen(game)
	assert_eq(screen._parents["seeing_fin"], ["fin", "eye"] as Array[String])
	var band: Color = TreeScreen.BAND_COLORS["body"]
	for parent_id: String in ["fin", "eye"]:
		var line: Dictionary = screen.line_look(parent_id, "seeing_fin")
		var color: Color = line["color"]
		assert_eq(Color(color, 1.0), band, parent_id)
		var plain: Dictionary = (
			TreeScreen.OPEN_LINE if game.unlocked.has(parent_id) else TreeScreen.SHUT_LINE
		)
		assert_eq(line["width"], TreeScreen.LINE_PX, "as wide as other lines")
		assert_true(is_equal_approx(color.a, plain["alpha"]), "as bright as other lines")
		var points: PackedVector2Array = screen.parent_line(parent_id, "seeing_fin")
		var card := (screen.get_node("%Canvas/seeing_fin") as Control).get_rect()
		assert_eq(points[-1], Vector2(card.position.x, card.get_center().y), "meets its left side")
	screen.free()


func test_a_reshape_line_is_dashed() -> void:
	var game := _game_with(_reshape_tree())
	var screen := _open_screen(game)
	assert_true(screen.line_look("fin", "wing")["dashed"], "the fin turns into the wing")
	assert_true(not screen.line_look("root", "fin")["dashed"], "a plain line")
	assert_true(not screen.line_look("fin", "big_fin")["dashed"], "a grow step")
	screen.free()


func test_a_reshaped_away_trait_draws_at_half_alpha() -> void:
	var game := _game_with(_reshape_tree())
	var screen := _open_screen(game)
	var fin: Button = screen.get_node("%Canvas/fin")
	assert_eq(fin.modulate, Color.WHITE, "held and still acting")
	game.unlocked.append("wing")
	screen.show_changes(0.0)
	assert_eq(fin.modulate.a, 0.5)
	assert_eq(game.node_state("fin"), GameState.NodeState.UNLOCKED, "its unlocked look")
	assert_eq(game.node_state("big_fin"), GameState.NodeState.CAN_UNLOCK, "its child is open")
	var foam: Color = screen._palette["foam"]
	assert_eq(screen.line_look("fin", "big_fin")["color"], foam, "an open foam line")
	screen.free()


func _reshape_tree() -> Array:
	var wing := _entry("wing", 2, ["fin"])
	wing[TraitCatalog.STEP] = TraitCatalog.RESHAPE
	wing[TraitCatalog.RESHAPES] = "fin"
	var big_fin := _entry("big_fin", 2, ["fin"])
	big_fin[TraitCatalog.STEP] = TraitCatalog.GROW
	return [_entry("root", 0, []), _entry("fin", 1, ["root"]), wing, big_fin]


func _game_with(tree: Array) -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = tree
	game.unlocked = ["root", "fin"] as Array[String]
	game.starting_count = 2
	game.evolution_points = 50
	return game


func _fusion(id: String, tier: int, after: Array) -> Dictionary:
	var entry := _entry(id, tier, after)
	entry[TraitCatalog.FUSION] = true
	return entry


func _entry(id: String, tier: int, after: Array, kind: String = "body") -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"description": "A made-up trait.",
		"kind": kind if tier > 0 else "origin",
		"tier": tier,
		"after": after,
		"excludes": [],
		"requires": {},
	}


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
