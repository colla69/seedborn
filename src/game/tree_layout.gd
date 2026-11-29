## The cells of a skill tree's traits on a grid, so that a branch reads top to bottom and
## few lines cross. Each tier 1 trait starts a column. A tier 2 or tier 3 trait goes into
## the column of one of its parents, below it. The tiers keep their order from top to
## bottom, and each tier takes as many rows as its fullest column needs.
##
## The order of the columns comes from the barycenter method: each tier is sorted by the
## average place of the traits it links to, in passes down and up the tiers.
##
##   var cells := TreeLayout.arrange(game.tree)
##   var cell: Vector2i = cells["thick_fur"]  # x is the column, y the row
extends RefCounted

const TIERS := [1, 2, 3]
## Down and up passes of the barycenter method.
const PASSES := 3


## Trait id → Vector2i(column, row) for every entry of the tree.
static func arrange(tree: Array) -> Dictionary:
	var parents := parents_in_tree(tree)
	var children := _children(parents)
	var order := _order_tiers(tree, parents, children)
	var columns := _columns(order, parents, children)
	for tier_index: int in range(1, order.size()):
		_sort_by_parent_distance(order[tier_index], parents, columns)
	return _cells(order, columns)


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


static func _children(parents: Dictionary) -> Dictionary:
	var children := {}
	for id: String in parents:
		children[id] = [] as Array[String]
	for id: String in parents:
		for parent_id: String in parents[id]:
			children[parent_id].append(id)
	return children


## The ids of each tier, sorted so that linked traits sit close to each other.
static func _order_tiers(tree: Array, parents: Dictionary, children: Dictionary) -> Array:
	var order: Array = []
	for tier: int in TIERS:
		var ids: Array[String] = []
		for entry: Dictionary in tree:
			if int(entry["tier"]) == tier:
				ids.append(entry["id"])
		order.append(ids)
	for pass_index: int in PASSES:
		for tier_index: int in range(1, order.size()):
			_sort_by_links(order[tier_index], parents, _places(order))
		for tier_index: int in range(order.size() - 2, -1, -1):
			_sort_by_links(order[tier_index], children, _places(order))
	return order


## Trait id → its place in its tier, from 0 to 1, so tiers of different sizes compare.
static func _places(order: Array) -> Dictionary:
	var places := {}
	for ids: Array[String] in order:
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


## Trait id → its column. A trait with several parents goes under the one with the most
## children, or between them when there is a tie.
static func _columns(order: Array, parents: Dictionary, children: Dictionary) -> Dictionary:
	var columns := {}
	var tier_one: Array[String] = order[0]
	for index: int in tier_one.size():
		columns[tier_one[index]] = index
	for tier_index: int in range(1, order.size()):
		for id: String in order[tier_index]:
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
## column. The line to such a child runs down beside the column in the parent's lane, and
## two parents whose lines span overlapping rows get different lanes.
static func side_lanes(tree: Array, cells: Dictionary) -> Dictionary:
	var spans := {}
	var parents := parents_in_tree(tree)
	for id: String in parents:
		var cell: Vector2i = cells[id]
		for parent_id: String in parents[id]:
			var parent_cell: Vector2i = cells[parent_id]
			if parent_cell.x == cell.x:
				var end: int = spans.get(parent_id, parent_cell.y)
				spans[parent_id] = maxi(end, cell.y)
	var parent_ids: Array = spans.keys()
	parent_ids.sort_custom(
		func(a: String, b: String) -> bool:
			return (cells[a] as Vector2i).y < (cells[b] as Vector2i).y
	)
	var lanes := {}
	# Column → the last row each of its lanes is taken to.
	var lane_ends := {}
	for parent_id: String in parent_ids:
		var cell: Vector2i = cells[parent_id]
		var ends: Array[int] = []
		ends.assign(lane_ends.get(cell.x, []))
		var lane := 0
		while lane < ends.size() and ends[lane] >= cell.y:
			lane += 1
		if lane == ends.size():
			ends.append(0)
		ends[lane] = spans[parent_id]
		lane_ends[cell.x] = ends
		lanes[parent_id] = lane
	return lanes


static func _cells(order: Array, columns: Dictionary) -> Dictionary:
	var cells := {}
	var first_row := 0
	for ids: Array[String] in order:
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
