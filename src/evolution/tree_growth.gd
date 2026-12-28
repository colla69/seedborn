## One species' path choices on the three trees, by the rules of "How a tree grows" in
## research/concept.md: one choice per step, crossing to a neighbouring path, the costs,
## shedding and the needs of the Spark of Mind. It holds no points: the caller pays.
##
##   var growth := TreeGrowth.new(ThreeTrees.deal(paths_seed, dials), dials)
##   var first: Dictionary = growth.choices("body")[0]
##   if first["open"]:
##       points -= growth.cost(first["id"])
##       growth.take(first["id"], growth.cost(first["id"]))
extends RefCounted

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")

const COSTS: Array[int] = [5, 10, 20, 35, 60]
const HANDS := "hands"
## Hands can be left at any step, but joined only at step 1 or at this step.
const HANDS_JOINED_AT := 5
const SENSES := "senses"
const BODY := "body"
const SENSES_STEP_FOR_SPARK := 4
const TOOL_HANDS := "tool_hands"
const SPARK_POINTS := 100

const NEEDS_TEXT := "Needs %s"
const TOO_FAR_TEXT := "Too far from %s"
const HANDS_TEXT := "The Hands path can only be joined at step 5"
const SENSES_NEED_TEXT := "Senses at step 4"
const MIND_NEED_TEXT := "Tool Hands, or any tree at step 5"
const POINTS_NEED_TEXT := "100 EP"
## The path index before step 1, where no path is taken yet.
const NO_PATH := -1
const PROGRESS_TEXT := "%d of %d"
const TOOL_HANDS_PROGRESS := "Tool Hands held"
const SPARK_HOW_TEXT := (
	"It needs three things: step %d on the Senses tree, " + "%s or step %d on any tree, and %d EP."
)

var _dials: Dictionary
## Tree id to its three dealt path ids, in the order they stand in.
var _paths: Dictionary
## Tree id to the index in _paths of the path taken at each step, lowest step first.
var _taken: Dictionary = {}
## Tree id to the points paid for each step, lowest step first.
var _paid: Dictionary = {}


## paths is the deal of ThreeTrees.deal(); dials are the planet's, from Planet.to_dict().
func _init(paths: Dictionary, dials: Dictionary) -> void:
	_paths = paths
	_dials = dials
	for tree_id: String in paths:
		_taken[tree_id] = [] as Array[int]
		_paid[tree_id] = [] as Array[int]


## The three traits of the next step in the order of the deal, each with "open" and,
## when closed, the "reason" for the player. Empty when the tree is grown to the top.
func choices(tree_id: String) -> Array[Dictionary]:
	var step := height(tree_id) + 1
	var found: Array[Dictionary] = []
	if step > ThreeTrees.STEPS:
		return found
	var current := _current(tree_id, step)
	var near_open := _near_is_open(tree_id, current, step)
	var order: Array = _paths[tree_id]
	for index: int in order.size():
		var choice := ThreeTrees.trait_at(tree_id, order[index], step).duplicate()
		choice["reason"] = _closed_because(tree_id, index, step, current, near_open)
		choice["open"] = choice["reason"] == ""
		found.append(choice)
	return found


## Takes an open choice of the next step. paid is what the caller paid for it, 0 for a
## free step. The part is for PartGrowth; a path has none.
func take(trait_id: String, paid: int, _part: String = "") -> void:
	var found := ThreeTrees.trait_by_id(trait_id)
	var tree_id: String = found["tree"]
	assert(_is_open_choice(tree_id, trait_id), "%s is not an open choice" % trait_id)
	_taken[tree_id].append(_paths[tree_id].find(found["path"]))
	_paid[tree_id].append(paid)


func cost(trait_id: String, _part: String = "") -> int:
	var step: int = ThreeTrees.trait_by_id(trait_id)["step"]
	return COSTS[step - 1]


## The trait or answer with this id, or an empty Dictionary. Read it, do not change it.
func trait_of(trait_id: String) -> Dictionary:
	return ThreeTrees.trait_by_id(trait_id)


## What the trait or answer does to the stats, as stat id to amount.
func stats_of(trait_id: String) -> Dictionary:
	return ThreeTrees.stats(trait_id)


## Whether the planet lets the trait grow.
func can_grow(trait_id: String) -> bool:
	return ThreeTrees.can_grow(trait_id, _dials)


## Whether the trait changes no stat and gives no ability in the biome.
func is_useless_in(trait_id: String, biome: String) -> bool:
	return ThreeTrees.is_useless_in(trait_id, biome)


## Removes the topmost step of the tree and returns half of what was paid for it,
## rounded down.
func shed(tree_id: String) -> int:
	var paid: Array[int] = _paid[tree_id]
	assert(not paid.is_empty(), "%s has no step to shed" % tree_id)
	_taken[tree_id].pop_back()
	var last: int = paid.pop_back()
	return floori(last / 2.0)


## The names of the traits of the same step that stay closed while this one is held.
func closed_by(trait_id: String) -> Array[String]:
	var found := ThreeTrees.trait_by_id(trait_id)
	var names: Array[String] = []
	for path_id: String in _paths[found["tree"]]:
		if path_id != found["path"]:
			names.append(ThreeTrees.trait_at(found["tree"], path_id, found["step"])["name"])
	return names


func height(tree_id: String) -> int:
	return _taken[tree_id].size()


## All held trait ids, lowest step first, the trees in the order of ThreeTrees.trees().
func held() -> Array[String]:
	var ids: Array[String] = []
	for step: int in range(1, ThreeTrees.STEPS + 1):
		for tree: Dictionary in ThreeTrees.trees():
			var tree_id: String = tree["id"]
			if _taken.has(tree_id) and height(tree_id) >= step:
				ids.append(held_at(tree_id, step))
	return ids


## The names of the traits above each tree's top step that the species can still reach
## without shedding, by the crossing rules of choices(), that can grow on this planet,
## that work in the biome and that give one of the abilities: lowest step first, then the
## trees and their paths in the order of the deal.
func names_giving(wanted: Array, biome: String) -> Array[String]:
	var names: Array[String] = []
	var reach := {}
	for tree_id: String in _paths:
		reach[tree_id] = _reachable(tree_id)
	for step: int in range(1, ThreeTrees.STEPS + 1):
		for tree_id: String in _paths:
			for index: int in reach[tree_id].get(step, [] as Array[int]):
				var found := ThreeTrees.trait_at(tree_id, _paths[tree_id][index], step)
				var trait_id: String = found["id"]
				if (
					ThreeTrees.can_grow(trait_id, _dials)
					and ThreeTrees.gives_in(trait_id, wanted, biome)
				):
					names.append(found["name"])
	return names


## The abilities of all held traits that are not useless in the biome, each once.
func abilities(biome: String) -> Array[String]:
	var found: Array[String] = []
	for trait_id: String in _useful_in(biome):
		for ability: String in ThreeTrees.trait_by_id(trait_id)["abilities"]:
			if not found.has(ability):
				found.append(ability)
	return found


## The stats of all held traits that are not useless in the biome, as stat id to sum.
func stats(biome: String) -> Dictionary:
	var sums := {}
	for trait_id: String in _useful_in(biome):
		var changes := ThreeTrees.stats(trait_id)
		for stat: String in changes:
			sums[stat] = sums.get(stat, 0) + changes[stat]
	return sums


## What the Spark of Mind needs, as one sentence for the help page.
func spark_how() -> String:
	return (
		SPARK_HOW_TEXT
		% [
			SENSES_STEP_FOR_SPARK,
			ThreeTrees.trait_by_id(TOOL_HANDS)["name"],
			ThreeTrees.STEPS,
			SPARK_POINTS,
		]
	)


## The three needs of the Spark of Mind, each with its "text", whether it is "met" and
## its "progress", such as "3 of 4".
func spark_needs(points: int) -> Array[Dictionary]:
	var senses := height(SENSES)
	var tallest := 0
	for tree_id: String in _taken:
		tallest = maxi(tallest, height(tree_id))
	var has_tool_hands := held().has(TOOL_HANDS)
	var mind_progress := PROGRESS_TEXT % [tallest, ThreeTrees.STEPS]
	if has_tool_hands:
		mind_progress = TOOL_HANDS_PROGRESS
	return [
		_need(
			SENSES_NEED_TEXT,
			senses >= SENSES_STEP_FOR_SPARK,
			PROGRESS_TEXT % [mini(senses, SENSES_STEP_FOR_SPARK), SENSES_STEP_FOR_SPARK],
		),
		_need(MIND_NEED_TEXT, has_tool_hands or tallest >= ThreeTrees.STEPS, mind_progress),
		_need(
			POINTS_NEED_TEXT,
			points >= SPARK_POINTS,
			PROGRESS_TEXT % [mini(points, SPARK_POINTS), SPARK_POINTS],
		),
	]


## Step to the path indexes the species can reach at that step from the tree's top, for
## every step above the top.
func _reachable(tree_id: String) -> Dictionary:
	var found := {}
	var at: Array[int] = [_current(tree_id, height(tree_id) + 1)]
	for step: int in range(height(tree_id) + 1, ThreeTrees.STEPS + 1):
		var next: Array[int] = []
		for current: int in at:
			var near_open := _near_is_open(tree_id, current, step)
			for index: int in (_paths[tree_id] as Array).size():
				var open := _closed_because(tree_id, index, step, current, near_open) == ""
				if open and not next.has(index):
					next.append(index)
		found[step] = next
		at = next
	return found


## The index of the path taken at the step below, NO_PATH at step 1.
func _current(tree_id: String, step: int) -> int:
	if step == 1:
		return NO_PATH
	return _taken[tree_id][step - 2]


## "" when the path at index can be chosen at step after the path at current, or the
## reason it cannot.
func _closed_because(
	tree_id: String, index: int, step: int, current: int, near_open: bool
) -> String:
	var path_id: String = _paths[tree_id][index]
	var needs: Dictionary = ThreeTrees.trait_at(tree_id, path_id, step).get("planet", {})
	if not ThreeTrees.Conditions.meets(_dials, needs):
		return NEEDS_TEXT % ConditionIcons.requires(needs)
	if step == 1:
		return ""
	if absi(index - current) > 1 and near_open:
		return TOO_FAR_TEXT % _path_name(tree_id, _paths[tree_id][current])
	if _joins_hands_too_early(tree_id, index, step, current):
		return HANDS_TEXT
	return ""


## Whether the path just taken or a path beside it can grow at step.
func _near_is_open(tree_id: String, current: int, step: int) -> bool:
	if step == 1:
		return true
	var order: Array = _paths[tree_id]
	for index: int in range(maxi(current - 1, 0), mini(current + 2, order.size())):
		var grows := ThreeTrees.can_grow(
			ThreeTrees.trait_at(tree_id, order[index], step)["id"], _dials
		)
		if grows and not _joins_hands_too_early(tree_id, index, step, current):
			return true
	return false


func _joins_hands_too_early(tree_id: String, index: int, step: int, current: int) -> bool:
	if step == 1 or step >= HANDS_JOINED_AT or _paths[tree_id][index] != HANDS:
		return false
	return index != current


func _is_open_choice(tree_id: String, trait_id: String) -> bool:
	for choice: Dictionary in choices(tree_id):
		if choice["id"] == trait_id:
			return choice["open"]
	return false


## The ids of the tree's three paths in the order of the deal. Read it, do not change it.
func path_ids(tree_id: String) -> Array:
	return _paths[tree_id]


## The id of the trait held at the step, which must be at most height(tree_id).
func held_at(tree_id: String, step: int) -> String:
	var path_id: String = _paths[tree_id][_taken[tree_id][step - 1]]
	return ThreeTrees.trait_at(tree_id, path_id, step)["id"]


func _useful_in(biome: String) -> Array[String]:
	var useful: Array[String] = []
	for trait_id: String in held():
		if not ThreeTrees.is_useless_in(trait_id, biome):
			useful.append(trait_id)
	return useful


func _path_name(tree_id: String, path_id: String) -> String:
	for tree: Dictionary in ThreeTrees.trees():
		if tree["id"] == tree_id:
			for path: Dictionary in tree["paths"]:
				if path["id"] == path_id:
					return path["name"]
	return path_id


func _need(text: String, met: bool, progress: String) -> Dictionary:
	return {"text": text, "met": met, "progress": progress}
