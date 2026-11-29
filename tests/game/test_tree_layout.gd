extends "res://tests/test_case.gd"

const TreeLayout := preload("res://src/game/tree_layout.gd")
const GameState := preload("res://src/game/game_state.gd")

const SEEDS := 50
const MAX_LANES := 4


func test_no_two_traits_share_a_cell_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		assert_eq(cells.size(), tree.size(), "seed %d" % seed_value)
		var taken := {}
		for id: String in cells:
			assert_true(not taken.has(cells[id]), "seed %d: %s" % [seed_value, id])
			taken[cells[id]] = true


func test_every_trait_sits_below_a_parent_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var parents := TreeLayout.parents_in_tree(tree)
		for entry: Dictionary in tree:
			var parent_ids: Array[String] = parents[entry["id"]]
			if int(entry["tier"]) == 1:
				continue
			var cell: Vector2i = cells[entry["id"]]
			var lowest := 1 << 30
			var highest := -1
			for parent_id: String in parent_ids:
				var parent_cell: Vector2i = cells[parent_id]
				assert_true(parent_cell.y < cell.y, "seed %d: %s" % [seed_value, entry["id"]])
				lowest = mini(lowest, parent_cell.x)
				highest = maxi(highest, parent_cell.x)
			var label := "seed %d: %s in column %d" % [seed_value, entry["id"], cell.x]
			assert_true(cell.x >= lowest and cell.x <= highest, label)


func test_lines_cross_half_as_often_as_in_one_row_per_tier_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var plain := _crossings(tree, _one_row_per_tier(tree))
		var arranged := _crossings(tree, TreeLayout.arrange(tree))
		var label := "seed %d: %d crossings, plain %d" % [seed_value, arranged, plain]
		assert_true(arranged * 2 <= plain, label)


func test_tiers_go_from_top_to_bottom() -> void:
	var tree: Array = _tree(42)
	var cells := TreeLayout.arrange(tree)
	for upper: Dictionary in tree:
		for lower: Dictionary in tree:
			if int(lower["tier"]) > int(upper["tier"]):
				var cell: Vector2i = cells[lower["id"]]
				assert_true(cell.y > (cells[upper["id"]] as Vector2i).y, lower["id"])


func test_a_trait_with_tied_parents_goes_between_them() -> void:
	var tree: Array = [
		_entry("left", 1, []),
		_entry("middle", 1, []),
		_entry("right", 1, []),
		_entry("child", 2, ["left", "right"]),
		_entry("child_of_middle", 2, ["middle"]),
	]
	var cells := TreeLayout.arrange(tree)
	var left: int = (cells["left"] as Vector2i).x
	var right: int = (cells["right"] as Vector2i).x
	assert_eq((cells["child"] as Vector2i).x, roundi((left + right) / 2.0))


func test_a_trait_goes_under_the_parent_with_most_children() -> void:
	var tree: Array = [
		_entry("busy", 1, []),
		_entry("quiet", 1, []),
		_entry("shared", 2, ["busy", "quiet"]),
		_entry("only_busy", 2, ["busy"]),
	]
	var cells := TreeLayout.arrange(tree)
	assert_eq((cells["shared"] as Vector2i).x, (cells["busy"] as Vector2i).x)


func test_side_lines_in_one_column_get_their_own_lanes() -> void:
	var tree: Array = [
		_entry("trunk", 1, []),
		_entry("first", 2, ["trunk"]),
		_entry("second", 2, ["trunk"]),
		_entry("first_child", 3, ["first"]),
		_entry("second_child", 3, ["second"]),
	]
	var cells := TreeLayout.arrange(tree)
	var lanes := TreeLayout.side_lanes(tree, cells)
	assert_eq(lanes.size(), 3)
	assert_true(lanes["trunk"] != lanes["first"] and lanes["trunk"] != lanes["second"])
	assert_true(lanes["first"] != lanes["second"])


func test_overlapping_side_lines_never_share_a_lane_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var lanes := TreeLayout.side_lanes(tree, cells)
		var spans := _side_spans(tree, cells)
		for id: String in lanes:
			# The tree screen leaves room beside a column for this many lanes.
			assert_true(int(lanes[id]) < MAX_LANES, "seed %d: %s" % [seed_value, id])
		for a: String in spans:
			for b: String in spans:
				var same_column := (cells[a] as Vector2i).x == (cells[b] as Vector2i).x
				var overlap: bool = spans[a].x <= spans[b].y and spans[b].x <= spans[a].y
				if a < b and same_column and overlap:
					assert_true(lanes[a] != lanes[b], "seed %d: %s and %s" % [seed_value, a, b])


## Parent id → Vector2i(first row, last row) of its line down its own column.
func _side_spans(tree: Array, cells: Dictionary) -> Dictionary:
	var spans := {}
	var parents := TreeLayout.parents_in_tree(tree)
	for id: String in parents:
		for parent_id: String in parents[id]:
			var parent_cell: Vector2i = cells[parent_id]
			var cell: Vector2i = cells[id]
			if parent_cell.x == cell.x:
				var span: Vector2i = spans.get(parent_id, Vector2i(parent_cell.y, cell.y))
				spans[parent_id] = Vector2i(span.x, maxi(span.y, cell.y))
	return spans


func _tree(seed_value: int) -> Array:
	return GameState.new_game(seed_value, seed_value % 2 == 0).tree


func _entry(id: String, tier: int, after: Array) -> Dictionary:
	return {"id": id, "tier": tier, "after": after}


## The plain order: each tier in one row, in catalog order.
func _one_row_per_tier(tree: Array) -> Dictionary:
	var cells := {}
	var used := {}
	for entry: Dictionary in tree:
		var tier := int(entry["tier"])
		cells[entry["id"]] = Vector2i(used.get(tier, 0), tier)
		used[tier] = used.get(tier, 0) + 1
	return cells


## Pairs of parent lines, straight from cell to cell, that cross between their ends.
func _crossings(tree: Array, cells: Dictionary) -> int:
	var lines: Array = []
	var parents := TreeLayout.parents_in_tree(tree)
	for id: String in parents:
		for parent_id: String in parents[id]:
			lines.append([Vector2(cells[parent_id]), Vector2(cells[id])])
	var count := 0
	for first: int in lines.size():
		for second: int in range(first + 1, lines.size()):
			if _cross(lines[first], lines[second]):
				count += 1
	return count


func _cross(a: Array, b: Array) -> bool:
	var a_sides: float = _side(a[0], a[1], b[0]) * _side(a[0], a[1], b[1])
	var b_sides: float = _side(b[0], b[1], a[0]) * _side(b[0], b[1], a[1])
	return a_sides < 0 and b_sides < 0


func _side(from: Vector2, to: Vector2, point: Vector2) -> float:
	return signf((to - from).cross(point - from))
