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


func test_every_child_is_in_the_column_right_of_its_parents_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var parents := TreeLayout.parents_in_tree(tree)
		for entry: Dictionary in tree:
			var cell: Vector2i = cells[entry["id"]]
			assert_eq(cell.x, int(entry["tier"]), "seed %d: %s" % [seed_value, entry["id"]])
			for parent_id: String in parents[entry["id"]]:
				var label := "seed %d: %s after %s" % [seed_value, entry["id"], parent_id]
				assert_eq((cells[parent_id] as Vector2i).x, cell.x - 1, label)


func test_a_child_stands_in_its_first_parents_row_or_below_it_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		# Only the parents in the band of the trait: one of another kind stands in its own band.
		var parents := _band_parents(tree)
		var children := {}
		for id: String in parents:
			children[id] = [] as Array[String]
		for id: String in parents:
			for parent_id: String in parents[id]:
				children[parent_id].append(id)
		for id: String in parents:
			var parent_ids: Array[String] = parents[id]
			if parent_ids.is_empty():
				continue
			var row: int = (cells[id] as Vector2i).y
			var parent_row: int = (cells[parent_ids[0]] as Vector2i).y
			assert_true(row >= parent_row, "seed %d: %s above its parent" % [seed_value, id])
		# The first child of a trait, the one highest up, shares its row.
		for id: String in children:
			var highest := 1 << 30
			for child_id: String in children[id]:
				if (parents[child_id] as Array)[0] == id:
					highest = mini(highest, (cells[child_id] as Vector2i).y)
			if highest < 1 << 30:
				assert_eq(highest, (cells[id] as Vector2i).y, "seed %d: %s" % [seed_value, id])


func test_no_row_is_empty_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var cells := TreeLayout.arrange(_tree(seed_value))
		var rows := {}
		for id: String in cells:
			rows[(cells[id] as Vector2i).y] = true
		for row: int in rows.size():
			assert_true(rows.has(row), "seed %d: row %d is empty" % [seed_value, row])


func test_branches_stand_under_each_other_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var below := -1
		for levels: Array in TreeLayout.branches(tree):
			var top := 1 << 30
			var bottom := -1
			for id: String in _ids(levels):
				top = mini(top, (cells[id] as Vector2i).y)
				bottom = maxi(bottom, (cells[id] as Vector2i).y)
			assert_true(top > below, "seed %d: branch of %s" % [seed_value, levels[0][0]])
			below = bottom


func test_the_seed_of_life_is_the_one_root_at_the_top_left_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var found: Array = TreeLayout.branches(tree)
		assert_eq(found.size(), 1, "seed %d" % seed_value)
		assert_eq(found[0][0], ["seed_of_life"] as Array[String], "seed %d" % seed_value)
		assert_eq(TreeLayout.arrange(tree)["seed_of_life"], Vector2i(0, 0), "seed %d" % seed_value)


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


func test_a_path_reads_along_one_row() -> void:
	var tree: Array = [
		_entry("glow_eyes", 1, []),
		_entry("deep_eyes", 2, ["glow_eyes"]),
		_entry("echo_sense", 3, ["deep_eyes"]),
		_entry("night_ears", 3, ["deep_eyes"]),
		_entry("thick_fur", 1, []),
	]
	var cells := TreeLayout.arrange(tree)
	assert_eq(cells["glow_eyes"], Vector2i(0, 0))
	assert_eq(cells["deep_eyes"], Vector2i(1, 0))
	assert_eq(cells["echo_sense"], Vector2i(2, 0))
	assert_eq(cells["night_ears"], Vector2i(2, 1))
	assert_eq(cells["thick_fur"], Vector2i(0, 2))


func test_only_a_child_with_a_parent_in_another_row_gets_a_lane() -> void:
	var tree: Array = [
		_entry("trunk", 1, []),
		_entry("first", 2, ["trunk"]),
		_entry("second", 2, ["trunk"]),
		_entry("other", 1, []),
		_entry("shared", 2, ["other", "trunk"]),
	]
	var cells := TreeLayout.arrange(tree)
	var lanes := TreeLayout.lanes(tree, cells)
	assert_true(not lanes.has("first"), "first shares the row of trunk")
	assert_true(lanes.has("second"), "second is under trunk")
	assert_true(lanes.has("shared"), "trunk is rows above shared")
	assert_true(lanes["second"] != lanes["shared"], "their spans overlap")


func test_children_of_one_parent_share_its_lane() -> void:
	var tree: Array = [
		_entry("root", 0, []),
		_entry("first", 1, ["root"]),
		_entry("second", 1, ["root"]),
		_entry("third", 1, ["root"]),
	]
	var lanes := TreeLayout.lanes(tree, TreeLayout.arrange(tree))
	assert_eq(lanes, {"second": 0, "third": 0})


func test_overlapping_lanes_never_share_a_lane_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var lanes := TreeLayout.lanes(tree, cells)
		var spans := TreeLayout.lane_spans(tree, cells)
		var parents := TreeLayout.parents_in_tree(tree)
		for a: String in spans:
			for b: String in spans:
				var same_column := (cells[a] as Vector2i).x == (cells[b] as Vector2i).x
				var overlap: bool = spans[a].x <= spans[b].y and spans[b].x <= spans[a].y
				var one_trunk: bool = parents[a].size() == 1 and parents[a] == parents[b]
				if a < b and same_column and overlap and not one_trunk:
					assert_true(lanes[a] != lanes[b], "seed %d: %s and %s" % [seed_value, a, b])


func test_every_trait_stands_in_the_band_of_its_kind_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var cells := TreeLayout.arrange(tree)
		var bands := TreeLayout.bands(tree, cells)
		for entry: Dictionary in tree:
			var kind: String = entry["kind"]
			var label := "seed %d: %s" % [seed_value, entry["id"]]
			if not TreeLayout.KINDS.has(kind):
				continue
			var rows: Vector2i = bands[kind]
			var row: int = (cells[entry["id"]] as Vector2i).y
			assert_true(row >= rows.x and row <= rows.y, label)


func test_bands_follow_each_other_without_overlap_for_50_seeds() -> void:
	for seed_value: int in SEEDS:
		var tree: Array = _tree(seed_value)
		var bands := TreeLayout.bands(tree, TreeLayout.arrange(tree))
		var below := -1
		var order: Array[String] = []
		for kind: String in bands:
			var rows: Vector2i = bands[kind]
			assert_eq(rows.x, below + 1, "seed %d: %s" % [seed_value, kind])
			below = rows.y
			order.append(kind)
		var expected: Array[String] = []
		for kind: String in TreeLayout.KINDS:
			if order.has(kind):
				expected.append(kind)
		assert_eq(order, expected, "seed %d" % seed_value)


func test_the_seed_of_life_stands_in_the_first_row_of_the_first_band() -> void:
	var tree: Array = [
		_kind_entry("seed", "origin", 0, []),
		_kind_entry("nose", "sense", 1, ["seed"]),
		_kind_entry("fur", "body", 1, ["seed"]),
		_kind_entry("gut", "metabolism", 1, ["seed"]),
		_kind_entry("claws", "body", 1, ["seed"]),
	]
	var cells := TreeLayout.arrange(tree)
	assert_eq(cells["seed"], Vector2i(0, 0))
	assert_eq(
		TreeLayout.bands(tree, cells),
		{"body": Vector2i(0, 1), "sense": Vector2i(2, 2), "metabolism": Vector2i(3, 3)}
	)


func test_a_band_without_traits_is_left_out() -> void:
	var tree: Array = [
		_kind_entry("seed", "origin", 0, []),
		_kind_entry("gut", "metabolism", 1, ["seed"]),
		_kind_entry("fur", "body", 1, ["seed"]),
	]
	var bands := TreeLayout.bands(tree, TreeLayout.arrange(tree))
	assert_eq(bands.keys(), ["body", "metabolism"])


func test_a_trait_whose_parents_are_all_of_another_kind_keeps_the_column_of_its_tier() -> void:
	var tree: Array = [
		_kind_entry("seed", "origin", 0, []),
		_kind_entry("fur", "body", 1, ["seed"]),
		_kind_entry("nose", "sense", 1, ["seed"]),
		_kind_entry("hot_blood", "metabolism", 2, ["fur", "nose"]),
	]
	var cells := TreeLayout.arrange(tree)
	assert_eq(cells["hot_blood"], Vector2i(2, 2))


func _tree(seed_value: int) -> Array:
	return GameState.new_game(seed_value, seed_value % 2 == 0).tree


func _entry(id: String, tier: int, after: Array) -> Dictionary:
	return {"id": id, "tier": tier, "after": after}


## Trait id → its parents of its own kind or outside the bands, such as the seed of life.
func _band_parents(tree: Array) -> Dictionary:
	var kinds := {}
	for entry: Dictionary in tree:
		kinds[entry["id"]] = entry["kind"]
	var all := TreeLayout.parents_in_tree(tree)
	var found := {}
	for id: String in all:
		var same: Array[String] = []
		for parent_id: String in all[id]:
			if kinds[parent_id] == kinds[id] or not TreeLayout.KINDS.has(kinds[parent_id]):
				same.append(parent_id)
		found[id] = same
	return found


func _kind_entry(id: String, kind: String, tier: int, after: Array) -> Dictionary:
	return {"id": id, "kind": kind, "tier": tier, "after": after}


func _ids(levels: Array) -> Array[String]:
	var ids: Array[String] = []
	for level: Array[String] in levels:
		ids.append_array(level)
	return ids
