## The cells of a skill tree's traits on a grid that reads left to right: a column for each
## tier of TIERS that has traits, in order, so the seed of life (tier 0) stands in column 0,
## a tier 5 trait in column 5 of a tree with every tier, and a path reads like a sentence.
## A tier without traits takes no column. A branch is a trait without a parent in the tree with
## everything after it, and the branches stand under each other. A trait
## with parents in two branches goes in the branch of its first parent, and stands in the
## row of that parent or below it: its first child shares its row, each further child takes
## the rows under the ones before. So no row is empty.
##
## The order of the children of one trait comes from the barycenter method: each tier is
## sorted by the average place of the traits it links to, in passes down and up the tiers.
##
## The traits stand in bands by their kind, one band under the other in the order of
## KINDS, and the rules above hold inside each band. A trait of a kind outside KINDS, such
## as the seed of life, stands in the first band and is a parent in every band. A trait
## whose parents are all in other bands starts a branch in the column of its tier.
##
##   var cells := TreeLayout.arrange(game.tree)
##   var cell: Vector2i = cells["thick_fur"]  # x is the column, y the row
##   var rows: Vector2i = TreeLayout.bands(game.tree, cells)["body"]  # first and last row
extends RefCounted

const TIERS := [0, 1, 2, 3, 4, 5, 6]
## Down and up passes of the barycenter method.
const PASSES := 3
## The kinds of traits that get a band, from the top down.
const KINDS: Array[String] = ["body", "sense", "metabolism"]


## Trait id → Vector2i(column, row) for every entry of the tree. The rows of each band come
## after the rows of the band above it, and so do the rows of each branch in a band.
static func arrange(tree: Array) -> Dictionary:
	var columns := columns_of(tree)
	var cells := {}
	var first_row := 0
	for band: Array in _band_trees(tree):
		var parents := parents_in_tree(band)
		var band_cells := {}
		for levels: Array in branches(band):
			first_row = _arrange_branch(
				levels, _in_branch(parents, levels), columns, first_row, band_cells
			)
		# Without overwrite: a trait outside the bands keeps its cell in the first band.
		cells.merge(band_cells)
	return cells


## Trait id → its column: the place of its tier among the tiers of TIERS that have traits.
static func columns_of(tree: Array) -> Dictionary:
	var used := {}
	for entry: Dictionary in tree:
		used[int(entry["tier"])] = true
	var column_of_tier := {}
	for tier: int in TIERS:
		if used.has(tier):
			column_of_tier[tier] = column_of_tier.size()
	var found := {}
	for entry: Dictionary in tree:
		found[entry["id"]] = column_of_tier[int(entry["tier"])]
	return found


## Kind → Vector2i(first row, last row) of its band, from the top down, for each kind with
## traits in the tree. The first band starts at row 0.
static func bands(tree: Array, cells: Dictionary) -> Dictionary:
	var last_rows := {}
	for entry: Dictionary in tree:
		var kind: String = entry.get("kind", "")
		if KINDS.has(kind):
			var row: int = (cells[entry["id"]] as Vector2i).y
			last_rows[kind] = maxi(int(last_rows.get(kind, row)), row)
	var found := {}
	var first_row := 0
	for kind: String in KINDS:
		if last_rows.has(kind):
			found[kind] = Vector2i(first_row, last_rows[kind])
			first_row = last_rows[kind] + 1
	return found


## The entries of each band, in the order of the tree. A tree with no kind of KINDS is one
## band. A trait outside the bands is in the first band and in each band it is a parent in.
static func _band_trees(tree: Array) -> Array:
	var found: Array = []
	for kind: String in KINDS:
		var named := {}
		for entry: Dictionary in tree:
			if entry.get("kind", "") == kind:
				for parent_id: String in entry.get("after", []):
					named[parent_id] = true
		var band: Array = tree.filter(
			func(entry: Dictionary) -> bool:
				var own: String = entry.get("kind", "")
				if own == kind:
					return true
				var outside := not KINDS.has(own)
				return outside and (found.is_empty() or named.has(entry["id"]))
		)
		if band.any(func(entry: Dictionary) -> bool: return entry.get("kind", "") == kind):
			found.append(band)
	return found if not found.is_empty() else [tree]


## The branches from the top down. A branch is a list of levels: its first trait alone,
## then the rest of its traits a tier per level, in the order of the tree. A trait without
## a parent in the tree starts a branch of its own.
static func branches(tree: Array) -> Array:
	var parents := parents_in_tree(tree)
	var roots: Array[String] = []
	var branch_of := {}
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
				branch_of[id] = roots.size()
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


## Trait id → the ids of its children in the tree.
static func children_in_tree(tree: Array) -> Dictionary:
	return _children(parents_in_tree(tree))


## Child id → its lane in the gap left of its column, 0 nearest the column, for every child
## with a parent in another row. The lines from its parents run along the lane to the
## child's row, and two children whose lanes span overlapping rows get different lanes.
## Children with the same one parent share a lane: their lines run down one trunk, so the
## many tier 1 traits under the seed of life do not need a lane each.
static func lanes(tree: Array, cells: Dictionary) -> Dictionary:
	var spans := lane_spans(tree, cells)
	var parents := parents_in_tree(tree)
	var group_of := {}
	var group_spans := {}
	var group_columns := {}
	for child_id: String in spans:
		var parent_ids: Array[String] = parents[child_id]
		var group := "after %s" % parent_ids[0] if parent_ids.size() == 1 else child_id
		var span: Vector2i = spans[child_id]
		if group_spans.has(group):
			var merged: Vector2i = group_spans[group]
			span = Vector2i(mini(merged.x, span.x), maxi(merged.y, span.y))
		group_of[child_id] = group
		group_spans[group] = span
		group_columns[group] = (cells[child_id] as Vector2i).x
	var group_lanes := _assign_lanes(group_spans, group_columns)
	var found := {}
	for child_id: String in group_of:
		found[child_id] = group_lanes[group_of[child_id]]
	return found


## Key → its lane, 0 nearest its column, so that two keys of one column whose spans
## overlap get different lanes.
static func _assign_lanes(spans: Dictionary, columns: Dictionary) -> Dictionary:
	var keys: Array = spans.keys()
	keys.sort_custom(
		func(a: String, b: String) -> bool:
			var a_first: int = (spans[a] as Vector2i).x
			var b_first: int = (spans[b] as Vector2i).x
			return a_first < b_first if a_first != b_first else a < b
	)
	var found := {}
	# Column → the last row each of its lanes is taken to.
	var lane_ends := {}
	for key: String in keys:
		var column: int = columns[key]
		var span: Vector2i = spans[key]
		var ends: Array[int] = []
		ends.assign(lane_ends.get(column, []))
		var lane := 0
		while lane < ends.size() and ends[lane] >= span.x:
			lane += 1
		if lane == ends.size():
			ends.append(0)
		ends[lane] = span.y
		lane_ends[column] = ends
		found[key] = lane
	return found


## Child id → Vector2i(first row, last row) of its lane, the rows of its parents and its
## own, for every child with a parent in another row.
static func lane_spans(tree: Array, cells: Dictionary) -> Dictionary:
	var spans := {}
	var parents := parents_in_tree(tree)
	for id: String in parents:
		var row: int = (cells[id] as Vector2i).y
		var span := Vector2i(row, row)
		for parent_id: String in parents[id]:
			var parent_row: int = (cells[parent_id] as Vector2i).y
			span = Vector2i(mini(span.x, parent_row), maxi(span.y, parent_row))
		if span.x != span.y:
			spans[id] = span
	return spans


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


## Puts the cells of one branch into cells, its first trait in the first row, each trait in
## the column of its tier, and returns the row after the branch. Sorts the levels in place.
static func _arrange_branch(
	levels: Array, parents: Dictionary, columns: Dictionary, first_row: int, cells: Dictionary
) -> int:
	_order_levels(levels, parents, _children(parents))
	# Each trait hangs under its first parent, which is in the branch by the rule of
	# branches, and the children of a trait keep the order of their level.
	var hanging := {}
	for ids: Array[String] in levels:
		for id: String in ids:
			hanging[id] = [] as Array[String]
			var parent_ids: Array[String] = parents[id]
			if not parent_ids.is_empty():
				hanging[parent_ids[0]].append(id)
	var root: String = levels[0][0]
	return _place(root, first_row, hanging, columns, cells)


## Places the trait in the row and its children from that row down, and returns the first
## row below them all.
static func _place(
	id: String, row: int, hanging: Dictionary, columns: Dictionary, cells: Dictionary
) -> int:
	cells[id] = Vector2i(columns[id], row)
	var child_ids: Array[String] = hanging[id]
	if child_ids.is_empty():
		return row + 1
	var next_row := row
	for child_id: String in child_ids:
		next_row = _place(child_id, next_row, hanging, columns, cells)
	return next_row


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
