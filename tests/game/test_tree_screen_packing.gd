## The packed tree screen: branches side by side, small gaps between rows, and lines that
## stay inside their branch.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const GameState := preload("res://src/game/game_state.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")

## The gaps of the #77 layout, which stacked the branches under each other.
const STACKED_TIER_GAP := 72.0
const STACKED_BRANCH_GAP := 120.0


func test_rows_of_nodes_are_at_most_a_row_gap_and_a_tier_gap_apart_for_20_seeds() -> void:
	for seed_value: int in 20:
		var screen := _open_screen(GameState.new_game(seed_value, seed_value % 2 == 0))
		var tops: Array[float] = []
		var height := 0.0
		for button: Button in screen.get_node("%Canvas").get_children():
			height = button.size.y
			if not tops.has(button.position.y):
				tops.append(button.position.y)
		tops.sort()
		for index: int in range(1, tops.size()):
			var gap := tops[index] - tops[index - 1] - height
			var label := "seed %d: %d px above row %d" % [seed_value, gap, index]
			assert_true(gap <= TreeScreen.ROW_GAP + TreeScreen.TIER_GAP + 0.5, label)
		screen.free()


func test_the_packed_tree_is_at_most_60_percent_as_tall_as_the_stacked_one_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var bottom := 0.0
		for button: Button in screen.get_node("%Canvas").get_children():
			bottom = maxf(bottom, button.get_rect().end.y)
		var stacked := _stacked_height(game.tree)
		var label := "seed %d: %d px, stacked %d px" % [seed_value, bottom, stacked]
		assert_true(bottom <= 0.6 * stacked, label)
		screen.free()


func test_lines_inside_a_branch_stay_inside_it_for_20_seeds() -> void:
	for seed_value: int in 20:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		# Each column has its gap on the left, column 0 too, for the lines beside it.
		var column_gap := INF
		for button: Button in canvas.get_children():
			column_gap = minf(column_gap, button.position.x)
		var branch_of := TreeLayout.branch_index(game.tree)
		var left := {}
		var right := {}
		for id: String in branch_of:
			var rect := (canvas.get_node(id) as Button).get_rect()
			var branch: int = branch_of[id]
			left[branch] = minf(left.get(branch, INF), rect.position.x - column_gap)
			right[branch] = maxf(right.get(branch, -INF), rect.end.x)
		var parents := TreeLayout.parents_in_tree(game.tree)
		for id: String in parents:
			for parent_id: String in parents[id]:
				var branch: int = branch_of[parent_id]
				if branch_of[id] != branch:
					continue
				var label := "seed %d: %s to %s" % [seed_value, parent_id, id]
				for point: Vector2 in screen.parent_line(parent_id, id):
					assert_true(point.x >= left[branch] and point.x <= right[branch], label)
		screen.free()


func test_a_line_to_a_child_in_another_branch_runs_straight() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("root", 1),
		_entry("root_a", 2),
		_entry("root_b", 2),
		_entry("root_c", 2),
		_entry("lower", 1),
		_entry("shared", 3),
	]
	game.tree[5]["after"] = ["root_a", "lower"]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	var screen := _open_screen(game)
	assert_eq((screen.parent_line("lower", "shared") as PackedVector2Array).size(), 2)
	screen.free()


## The height of the tree as #77 laid it out: the branches under each other, 72 px between
## tiers and 120 px above each branch but the first.
func _stacked_height(tree: Array) -> float:
	var parents := TreeLayout.parents_in_tree(tree)
	var tiers := {}
	for entry: Dictionary in tree:
		tiers[entry["id"]] = int(entry["tier"])
	var top := 0.0
	for levels: Array in TreeLayout.branches(tree):
		var cells := TreeLayout.branch_cells(parents, levels)
		var tier_of_row := {}
		for id: String in cells:
			tier_of_row[(cells[id] as Vector2i).y] = tiers[id]
		for row: int in tier_of_row.size():
			if row == 0 and top > 0:
				top += STACKED_BRANCH_GAP
			elif row > 0 and tier_of_row[row] != tier_of_row[row - 1]:
				top += STACKED_TIER_GAP
			top += TreeScreen.NODE_SIZE.y + TreeScreen.ROW_GAP
	return top - TreeScreen.ROW_GAP


func _entry(id: String, tier: int) -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"description": "A made-up trait.",
		"kind": "body",
		"tier": tier,
		"after": [] if tier == 1 else ["root"],
		"excludes": [],
		"requires": {},
	}


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
