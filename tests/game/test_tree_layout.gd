extends "res://tests/test_case.gd"

const TreeLayout := preload("res://src/game/tree_layout.gd")
const GameState := preload("res://src/game/game_state.gd")

const SEEDS := 50


func test_no_two_traits_share_a_cell_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		assert_eq(cells.size(), tree.size(), "seed %d" % seed_value)
		var taken := {}
		for id: String in cells:
			assert_true(not taken.has(cells[id]), "seed %d: %s" % [seed_value, id])
			taken[cells[id]] = true


func test_every_branch_is_at_most_3_columns_wide_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var cells := TreeLayout.arrange(_tree(seed_value))
		for id: String in cells:
			var cell: Vector2i = cells[id]
			assert_true(cell.x >= 0 and cell.x < 3, "seed %d: %s at %s" % [seed_value, id, cell])


func test_branches_pack_side_by_side_like_words_in_a_line_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var shelf_top := 0
		var shelf_bottom := -1
		var next_column := 0
		for levels: Array in TreeLayout.branches(tree):
			var box := _box(cells, _ids(levels))
			var label := "seed %d: branch of %s at %s" % [seed_value, levels[0][0], box]
			if next_column + box.size.x > TreeLayout.MAX_COLUMNS:
				shelf_top = shelf_bottom + 1
				next_column = 0
			assert_eq(box.position, Vector2i(next_column, shelf_top), label)
			next_column += box.size.x
			shelf_bottom = maxi(shelf_bottom, box.end.y - 1)


func test_one_trait_branches_share_a_row_three_at_a_time() -> void:
	var tree: Array = []
	for index: int in 5:
		tree.append(_entry("single_%d" % index, 1, []))
	var cells := TreeLayout.arrange(tree)
	var expected := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for index: int in 5:
		assert_eq(cells["single_%d" % index], expected[index])


func test_every_tier_one_trait_starts_a_branch_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var tops: Array[String] = []
		for levels: Array in TreeLayout.branches(tree):
			tops.append(levels[0][0])
		for entry: Dictionary in tree:
			if int(entry["tier"]) == 1:
				assert_true(tops.has(entry["id"]), "seed %d: %s" % [seed_value, entry["id"]])


func test_every_trait_sits_below_its_parents_in_its_branch_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var parents := TreeLayout.parents_in_tree(tree)
		for levels: Array in TreeLayout.branches(tree):
			var members := _ids(levels)
			for level_index: int in range(1, levels.size()):
				for id: String in levels[level_index]:
					var cell: Vector2i = cells[id]
					var lowest := 1 << 30
					var highest := -1
					for parent_id: String in parents[id]:
						if not members.has(parent_id):
							continue
						var parent_cell: Vector2i = cells[parent_id]
						assert_true(parent_cell.y < cell.y, "seed %d: %s" % [seed_value, id])
						lowest = mini(lowest, parent_cell.x)
						highest = maxi(highest, parent_cell.x)
					# The level under the branch's first trait shares out the columns.
					if level_index >= 2:
						var label := "seed %d: %s in column %d" % [seed_value, id, cell.x]
						assert_true(cell.x >= lowest and cell.x <= highest, label)


func test_a_trait_goes_in_the_branch_of_its_first_parent() -> void:
	var tree: Array = [
		_entry("first", 1, []),
		_entry("second", 1, []),
		_entry("shared", 2, ["second", "first"]),
	]
	var found: Array = TreeLayout.branches(tree)
	assert_eq(found.size(), 2)
	assert_eq(_ids(found[0]), ["first"] as Array[String])
	assert_eq(_ids(found[1]), ["second", "shared"] as Array[String])


func test_lines_in_a_branch_cross_at_most_as_often_as_in_one_row_per_tier_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		for levels: Array in TreeLayout.branches(tree):
			var branch := _branch_tree(tree, levels)
			var plain := _crossings(branch, _one_row_per_tier(branch))
			var arranged := _crossings(branch, cells)
			var label := (
				"seed %d, branch of %s: %d crossings, plain %d"
				% [seed_value, levels[0][0], arranged, plain]
			)
			assert_true(arranged <= plain, label)


func test_tiers_go_from_top_to_bottom_in_each_branch() -> void:
	var tree: Array = _tree(42)
	var cells := TreeLayout.arrange(tree)
	for levels: Array in TreeLayout.branches(tree):
		for upper: int in levels.size():
			for lower: int in range(upper + 1, levels.size()):
				for upper_id: String in levels[upper]:
					for lower_id: String in levels[lower]:
						var cell: Vector2i = cells[lower_id]
						assert_true(cell.y > (cells[upper_id] as Vector2i).y, lower_id)


func test_a_trait_with_tied_parents_goes_between_them() -> void:
	var tree: Array = [
		_entry("root", 1, []),
		_entry("left", 2, ["root"]),
		_entry("middle", 2, ["root"]),
		_entry("right", 2, ["root"]),
		_entry("child", 3, ["left", "right"]),
		_entry("child_of_middle", 3, ["middle"]),
	]
	var cells := TreeLayout.arrange(tree)
	var left: int = (cells["left"] as Vector2i).x
	var right: int = (cells["right"] as Vector2i).x
	assert_true(left != right, "three traits share out three columns")
	assert_eq((cells["child"] as Vector2i).x, roundi((left + right) / 2.0))


func test_a_trait_goes_under_the_parent_with_most_children() -> void:
	var tree: Array = [
		_entry("root", 1, []),
		_entry("busy", 2, ["root"]),
		_entry("quiet", 2, ["root"]),
		_entry("shared", 3, ["busy", "quiet"]),
		_entry("only_busy", 3, ["busy"]),
	]
	var cells := TreeLayout.arrange(tree)
	assert_true((cells["busy"] as Vector2i).x != (cells["quiet"] as Vector2i).x, "two columns")
	assert_eq((cells["shared"] as Vector2i).x, (cells["busy"] as Vector2i).x)


func test_side_lines_in_one_column_get_their_own_lanes() -> void:
	var tree: Array = [
		_entry("trunk", 1, []),
		_entry("first", 2, ["trunk"]),
		_entry("first_child", 3, ["first"]),
		_entry("second_child", 3, ["first"]),
		_entry("late", 3, ["trunk"]),
	]
	var cells := TreeLayout.arrange(tree)
	var lanes := TreeLayout.side_lanes(tree, cells)
	assert_eq(lanes.size(), 2)
	assert_true(lanes["trunk"] != lanes["first"])


func test_a_line_to_a_child_in_another_branch_gets_no_lane() -> void:
	var tree: Array = [
		_entry("wide", 1, []),
		_entry("wide_a", 2, ["wide"]),
		_entry("wide_b", 2, ["wide"]),
		_entry("wide_c", 2, ["wide"]),
		_entry("lower", 1, []),
		_entry("shared", 3, ["wide_a", "lower"]),
	]
	var cells := TreeLayout.arrange(tree)
	# A three column branch fills the shelf, so lower starts the next one in column 0,
	# under shared.
	assert_eq((cells["lower"] as Vector2i).x, (cells["shared"] as Vector2i).x)
	assert_true(not TreeLayout.side_spans(tree, cells).has("lower"), "lower has no lane")


func test_overlapping_side_lines_never_share_a_lane_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var lanes := TreeLayout.side_lanes(tree, cells)
		var spans := TreeLayout.side_spans(tree, cells)
		for a: String in spans:
			for b: String in spans:
				var same_column := (cells[a] as Vector2i).x == (cells[b] as Vector2i).x
				var overlap: bool = spans[a].x <= spans[b].y and spans[b].x <= spans[a].y
				if a < b and same_column and overlap:
					assert_true(lanes[a] != lanes[b], "seed %d: %s and %s" % [seed_value, a, b])


func _tree(seed_value: int) -> Array:
	return GameState.new_game(seed_value, seed_value % 2 == 0).tree


func _entry(id: String, tier: int, after: Array) -> Dictionary:
	return {"id": id, "tier": tier, "after": after}


## The cells the ids take, as a box in columns and rows.
func _box(cells: Dictionary, ids: Array[String]) -> Rect2i:
	var box := Rect2i(cells[ids[0]], Vector2i.ONE)
	for id: String in ids:
		box = box.merge(Rect2i(cells[id], Vector2i.ONE))
	return box


func _ids(levels: Array) -> Array[String]:
	var ids: Array[String] = []
	for level: Array[String] in levels:
		ids.append_array(level)
	return ids


## The entries of one branch, with only the parents inside it.
func _branch_tree(tree: Array, levels: Array) -> Array:
	var members := _ids(levels)
	var branch: Array = []
	for entry: Dictionary in tree:
		if not members.has(entry["id"]):
			continue
		var copy := entry.duplicate()
		copy["after"] = (entry.get("after", []) as Array).filter(
			func(parent_id: String) -> bool: return members.has(parent_id)
		)
		branch.append(copy)
	return branch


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
