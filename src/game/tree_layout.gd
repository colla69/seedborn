## The cells of a skill tree's traits on a grid that fits a phone: the branches stand under
## each other, and no branch is wider than MAX_COLUMNS. A branch is a tier 1 trait with
## everything below it, and a trait with parents in two branches goes in the branch of its
## first parent. Inside a branch, the top tier under the branch's trait shares out the
## columns, and each lower trait goes into the column of one of its parents. The tiers keep
## their order from top to bottom, and each tier takes as many rows as its fullest column
## needs.
##
## The order inside a tier comes from the barycenter method: each tier is sorted by the
## average place of the traits it links to, in passes down and up the tiers.
##
##   var cells := TreeLayout.arrange(game.tree)
##   var cell: Vector2i = cells["thick_fur"]  # x is the column, y the row
extends RefCounted

const TIERS := [1, 2, 3]
## Down and up passes of the barycenter method.
const PASSES := 3
## The width of the grid, and so the widest a branch may be, so that it fits a phone.
const MAX_COLUMNS := 3


## Trait id → Vector2i(column, row) for every entry of the tree. The branches keep their
## order from branches(): left to right on a shelf, then shelf by shelf down. A shelf is as
## tall as its tallest branch.
static func arrange(tree: Array) -> Dictionary:
	var parents := parents_in_tree(tree)
	var cells := {}
	var shelf_row := 0
	var shelf_rows := 0
	var next_column := 0
	for levels: Array in branches(tree):
		var own := branch_cells(parents, levels)
		var extent := Vector2i.ZERO
		for id: String in own:
			extent = extent.max((own[id] as Vector2i) + Vector2i.ONE)
		if next_column > 0 and next_column + extent.x > MAX_COLUMNS:
			shelf_row += shelf_rows
			shelf_rows = 0
			next_column = 0
		for id: String in own:
			cells[id] = (own[id] as Vector2i) + Vector2i(next_column, shelf_row)
		next_column += extent.x
		shelf_rows = maxi(shelf_rows, extent.y)
	return cells


## Cells of one branch from branches(), with its first column and row at 0. parents comes
## from parents_in_tree(). Sorts the levels in place.
static func branch_cells(parents: Dictionary, levels: Array) -> Dictionary:
	return _arrange_branch(levels, _in_branch(parents, levels))


## The branches in order. A branch is a list of levels: its first trait alone, then the
## rest of its traits a tier per level, in the order of the tree. A trait without a parent
## in the tree starts a branch of its own.
static func branches(tree: Array) -> Array:
	var branch_of := branch_index(tree)
	var roots: Array[String] = []
	for tier: int in TIERS:
		for entry: Dictionary in tree:
			var id: String = entry["id"]
			if int(entry["tier"]) == tier and branch_of[id] == roots.size():
				roots.append(id)
	var found: Array = []
	for index: int in roots.size():
		var levels: Array = [[roots[index]] as Array[String]]
		for tier: int in TIERS:
			var ids: Array[String] = []
			for entry: Dictionary in tree:
				var id: String = entry["id"]
				if int(entry["tier"]) == tier and branch_of[id] == index and id != roots[index]:
					ids.append(id)
			if not ids.is_empty():
				levels.append(ids)
		found.append(levels)
	return found


## Trait id → the index of its branch in branches(). A trait goes in the branch of its
## first parent.
static func branch_index(tree: Array) -> Dictionary:
	var parents := parents_in_tree(tree)
	var branch_of := {}
	var count := 0
	# Tier by tier, so that a first parent has its branch before its children look it up.
	for tier: int in TIERS:
		for entry: Dictionary in tree:
			if int(entry["tier"]) != tier:
				continue
			var id: String = entry["id"]
			var parent_ids: Array[String] = parents[id]
			if not parent_ids.is_empty() and branch_of.has(parent_ids[0]):
				branch_of[id] = branch_of[parent_ids[0]]
			else:
				branch_of[id] = count
				count += 1
	return branch_of


## Trait id → the ids of its parents that are in the tree.
static func parents_in_tree(tree: Array) -> Dictionary:
	var present := {}
	for entry: Dictionary in tree:
		present[entry["id"]] = true
	var parents := {}
	for entry: Dictionary in tree:
		var found: Array[String] = []
		for parent_id: String in entry.get("after", []):
			if present.has(parent_id):
				found.append(parent_id)
		parents[entry["id"]] = found
	return parents


## Trait id → the ids of its parents in the same branch, for the traits of one branch.
static func _in_branch(parents: Dictionary, levels: Array) -> Dictionary:
	var members := {}
	for ids: Array[String] in levels:
		for id: String in ids:
			members[id] = true
	var found := {}
	for id: String in members:
		var inside: Array[String] = []
		for parent_id: String in parents[id]:
			if members.has(parent_id):
				inside.append(parent_id)
		found[id] = inside
	return found


## Cells of one branch, with its first row at 0. Sorts the levels in place.
static func _arrange_branch(levels: Array, parents: Dictionary) -> Dictionary:
	var children := _children(parents)
	_order_levels(levels, parents, children)
	var columns := _columns(levels, parents, children)
	for level_index: int in range(1, levels.size()):
		_sort_by_parent_distance(levels[level_index], parents, columns)
	return _cells(levels, columns)


static func _children(parents: Dictionary) -> Dictionary:
	var children := {}
	for id: String in parents:
		children[id] = [] as Array[String]
	for id: String in parents:
		for parent_id: String in parents[id]:
			children[parent_id].append(id)
	return children


## Sorts the ids of each level so that linked traits sit close to each other.
static func _order_levels(levels: Array, parents: Dictionary, children: Dictionary) -> void:
	for pass_index: int in PASSES:
		for level_index: int in range(1, levels.size()):
			_sort_by_links(levels[level_index], parents, _places(levels))
		for level_index: int in range(levels.size() - 2, -1, -1):
			_sort_by_links(levels[level_index], children, _places(levels))


## Trait id → its place in its level, from 0 to 1, so levels of different sizes compare.
static func _places(levels: Array) -> Dictionary:
	var places := {}
	for ids: Array[String] in levels:
		for index: int in ids.size():
			places[ids[index]] = (index + 0.5) / ids.size()
	return places


## Sorts ids by the average place of their links. An id without links keeps its place.
static func _sort_by_links(ids: Array[String], links: Dictionary, places: Dictionary) -> void:
	var keys := {}
	for id: String in ids:
		var linked: Array[String] = links[id]
		var total := 0.0
		for other: String in linked:
			total += places[other]
		keys[id] = total / linked.size() if not linked.is_empty() else places[id]
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			if keys[a] != keys[b]:
				return keys[a] < keys[b]
			return places[a] < places[b]
	)


## Trait id → its column. The level under the branch's first trait shares out up to
## MAX_COLUMNS columns in runs of neighbours, and the first trait stands above the middle.
## A lower trait with several parents goes under the one with the most children, or
## between them when there is a tie.
static func _columns(levels: Array, parents: Dictionary, children: Dictionary) -> Dictionary:
	var columns := {}
	var width := 1
	if levels.size() > 1:
		var top: Array[String] = levels[1]
		width = mini(top.size(), MAX_COLUMNS)
		for index: int in top.size():
			columns[top[index]] = floori(float(index * width) / top.size())
	var root: Array[String] = levels[0]
	columns[root[0]] = floori((width - 1) / 2.0)
	for level_index: int in range(2, levels.size()):
		for id: String in levels[level_index]:
			columns[id] = _column_under(parents[id], children, columns)
	return columns


static func _column_under(
	parent_ids: Array[String], children: Dictionary, columns: Dictionary
) -> int:
	if parent_ids.is_empty():
		return 0
	var most := 0
	for parent_id: String in parent_ids:
		most = maxi(most, children[parent_id].size())
	var total := 0
	var count := 0
	for parent_id: String in parent_ids:
		if children[parent_id].size() == most:
			total += columns[parent_id]
			count += 1
	return roundi(float(total) / count)


## Sorts ids by how far, in columns, their parents are on average, nearest first, and
## keeps the order otherwise. In a column, a line from a far parent to an upper trait
## would cross a line from a nearer parent to a lower one.
static func _sort_by_parent_distance(
	ids: Array[String], parents: Dictionary, columns: Dictionary
) -> void:
	var distances := {}
	var places := {}
	for index: int in ids.size():
		var id: String = ids[index]
		var parent_ids: Array[String] = parents[id]
		var total := 0.0
		for parent_id: String in parent_ids:
			total += absi(int(columns[parent_id]) - int(columns[id]))
		distances[id] = total / parent_ids.size() if not parent_ids.is_empty() else 0.0
		places[id] = index
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			if distances[a] != distances[b]:
				return distances[a] < distances[b]
			return places[a] < places[b]
	)


## Parent id → its lane, 0 nearest the column, for every parent with a child in its own
## column and its own branch. The line to such a child runs down beside the column in the
## parent's lane, and two parents whose lines span overlapping rows get different lanes. A
## line to a child in another branch runs straight across and needs no lane.
static func side_lanes(tree: Array, cells: Dictionary) -> Dictionary:
	var spans := side_spans(tree, cells)
	var parent_ids: Array = spans.keys()
	parent_ids.sort_custom(
		func(a: String, b: String) -> bool:
			return (spans[a] as Vector2i).x < (spans[b] as Vector2i).x
	)
	var lanes := {}
	# Column → the last row each of its lanes is taken to.
	var lane_ends := {}
	for parent_id: String in parent_ids:
		var column: int = (cells[parent_id] as Vector2i).x
		var span: Vector2i = spans[parent_id]
		var ends: Array[int] = []
		ends.assign(lane_ends.get(column, []))
		var lane := 0
		while lane < ends.size() and ends[lane] >= span.x:
			lane += 1
		if lane == ends.size():
			ends.append(0)
		ends[lane] = span.y
		lane_ends[column] = ends
		lanes[parent_id] = lane
	return lanes


## Parent id → Vector2i(first row, last row) of its lines beside its own column, for every
## parent with a child in that column and its own branch.
static func side_spans(tree: Array, cells: Dictionary) -> Dictionary:
	var spans := {}
	var parents := parents_in_tree(tree)
	var branch_of := branch_index(tree)
	for id: String in parents:
		var cell: Vector2i = cells[id]
		for parent_id: String in parents[id]:
			var parent_cell: Vector2i = cells[parent_id]
			if parent_cell.x == cell.x and branch_of[parent_id] == branch_of[id]:
				var span: Vector2i = spans.get(parent_id, Vector2i(parent_cell.y, parent_cell.y))
				spans[parent_id] = Vector2i(mini(span.x, cell.y), maxi(span.y, cell.y))
	return spans


static func _cells(levels: Array, columns: Dictionary) -> Dictionary:
	var cells := {}
	var first_row := 0
	for ids: Array[String] in levels:
		var rows_used := {}
		for id: String in ids:
			var column: int = columns[id]
			var row: int = rows_used.get(column, 0)
			cells[id] = Vector2i(column, first_row + row)
			rows_used[column] = row + 1
		var tallest := 0
		for column: int in rows_used:
			tallest = maxi(tallest, rows_used[column])
		first_row += tallest
	return cells
