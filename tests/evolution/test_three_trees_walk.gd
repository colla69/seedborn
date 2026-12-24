## Walks every path of every tree on every kind of planet, in every deal the pools allow,
## by the crossing rules of "How a tree grows" in research/concept.md.
extends "res://tests/test_case.gd"

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const Planet := preload("res://src/world/planet.gd")

const HANDS := "hands"
## Hands can be left, but nobody joins it at these steps.
const HANDS_CLOSED_FROM := 2
const HANDS_CLOSED_TO := 4
const FLY: Array[String] = ["fly_few", "fly_far"]
const CAVES := "deep_caves"
const MIDDLE := 2
const MAX_REPORTED := 5


func test_every_species_has_a_next_step() -> void:
	var stuck: Array[String] = []
	for dials: Dictionary in _planets():
		for tree: Dictionary in ThreeTrees.trees():
			for order: Array in _deals(tree, dials):
				var problem := _first_stuck(tree["id"], order, dials)
				if problem != "":
					stuck.append("%s %s on %s: %s" % [tree["id"], order, dials, problem])
	assert_eq(stuck.slice(0, MAX_REPORTED), [] as Array[String], "%d stuck" % stuck.size())


func test_every_harsh_land_has_a_first_answer_that_lets_a_group_stay() -> void:
	for land: Dictionary in ThreeTrees.lands():
		var live: Array = land["live"]
		if live.is_empty():
			continue
		var stays := false
		for tree: Dictionary in ThreeTrees.trees():
			var found := ThreeTrees.answer(land["danger"], tree["id"], 1)
			var abilities: Array = found.get("abilities", [])
			if abilities.any(func(ability: String) -> bool: return live.has(ability)):
				stays = true
		assert_true(stays, "%s has no answer of %s to stay" % [land["biome"], land["danger"]])


func test_flyers_get_to_every_land_but_water_and_caves() -> void:
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for entry: Dictionary in path["traits"]:
				for ability: String in entry["abilities"]:
					if FLY.has(ability):
						_assert_reaches_dry_lands(entry["id"], ability)


func _assert_reaches_dry_lands(trait_id: String, ability: String) -> void:
	for land: Dictionary in ThreeTrees.lands():
		var reach: Array = land["reach"]
		if reach.has("swim") or land["biome"] == CAVES:
			continue
		assert_true(reach.has(ability), "%s cannot get to %s" % [trait_id, land["biome"]])


## The rocks of the planet at index: every pair of materials in turn, so each path that
## needs a rock is native on some planets, and two rock paths of one tree meet on others.
func _rocks(index: int) -> Array:
	var pairs: Array[Array] = []
	for a: int in Planet.MATERIALS.size():
		for b: int in range(a + 1, Planet.MATERIALS.size()):
			pairs.append([Planet.MATERIALS[a], Planet.MATERIALS[b]])
	return pairs[index % pairs.size()]


## A planet for each combination of liquid, atmosphere and gravity, and for each of liquid,
## light and radiation, each with the next rocks from _rocks(); the other dials sit in the
## middle.
func _planets() -> Array[Dictionary]:
	var planets: Array[Dictionary] = []
	for liquid: String in Planet.LIQUIDS:
		for atmosphere: int in range(Planet.LEVEL_MIN, Planet.LEVEL_MAX + 1):
			for gravity: int in range(Planet.LEVEL_MIN, Planet.LEVEL_MAX + 1):
				var rocks := _rocks(planets.size())
				planets.append(_planet(liquid, atmosphere, gravity, MIDDLE, MIDDLE, rocks))
		for light: int in range(Planet.LEVEL_MIN, Planet.LEVEL_MAX + 1):
			for radiation: int in range(Planet.LEVEL_MIN, Planet.LEVEL_MAX + 1):
				var rocks := _rocks(planets.size())
				planets.append(_planet(liquid, MIDDLE, MIDDLE, light, radiation, rocks))
	return planets


func _planet(
	liquid: String, atmosphere: int, gravity: int, light: int, radiation: int, rocks: Array
) -> Dictionary:
	return {
		"temperature": MIDDLE,
		"light": light,
		"gravity": gravity,
		"radiation": radiation,
		"atmosphere": atmosphere,
		"liquid": liquid,
		"geology": rocks,
	}


## Every order of every set of paths that the rule of ThreeTrees.deal can give this tree
## on this planet.
func _deals(tree: Dictionary, dials: Dictionary) -> Array[Array]:
	var native: Array = []
	var anywhere: Array = []
	var unmet: Array = []
	for path: Dictionary in tree["paths"]:
		if not path.has("planet"):
			anywhere.append(path["id"])
		elif ThreeTrees.Conditions.meets(dials, path["planet"]):
			native.append(path["id"])
		else:
			unmet.append(path["id"])
	var fitting: Array = native + anywhere
	var sets: Array[Array] = []
	var size := ThreeTrees.PATHS_PER_TREE
	if fitting.size() < size:
		for filler: Array in _combinations(unmet, size - fitting.size()):
			sets.append(fitting + filler)
	else:
		var needed := mini(ThreeTrees.NATIVE_PATHS, native.size())
		for chosen: Array in _combinations(fitting, size):
			if chosen.filter(func(id: String) -> bool: return native.has(id)).size() >= needed:
				sets.append(chosen)
	var orders: Array[Array] = []
	for chosen: Array in sets:
		orders.append_array(_permutations(chosen))
	return orders


## Describes the first step a species cannot leave, or "" when every species can go on.
func _first_stuck(tree_id: String, order: Array, dials: Dictionary) -> String:
	var queue: Array[Vector2i] = []
	for index: int in order.size():
		if _grows(tree_id, order[index], 1, dials):
			queue.append(Vector2i(index, 1))
	if queue.is_empty():
		return "nothing grows at step 1"
	var seen := {}
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		if seen.has(at) or at.y == ThreeTrees.STEPS:
			continue
		seen[at] = true
		var next := _next_steps(tree_id, order, at, dials)
		if next.is_empty():
			return "no step after %s" % ThreeTrees.trait_at(tree_id, order[at.x], at.y)["id"]
		queue.append_array(next)
	return ""


## The neighbours and the path itself; when none of them is open, the far side too.
func _next_steps(tree_id: String, order: Array, at: Vector2i, dials: Dictionary) -> Array[Vector2i]:
	var near := _open(tree_id, order, at, [at.x - 1, at.x, at.x + 1], dials)
	if not near.is_empty():
		return near
	return _open(tree_id, order, at, [at.x - 2, at.x + 2], dials)


func _open(
	tree_id: String, order: Array, at: Vector2i, indices: Array[int], dials: Dictionary
) -> Array[Vector2i]:
	var step := at.y + 1
	var open: Array[Vector2i] = []
	for index: int in indices:
		if index < 0 or index >= order.size():
			continue
		var joins_hands: bool = order[index] == HANDS and index != at.x
		if joins_hands and step >= HANDS_CLOSED_FROM and step <= HANDS_CLOSED_TO:
			continue
		if _grows(tree_id, order[index], step, dials):
			open.append(Vector2i(index, step))
	return open


func _grows(tree_id: String, path_id: String, step: int, dials: Dictionary) -> bool:
	return ThreeTrees.can_grow(ThreeTrees.trait_at(tree_id, path_id, step)["id"], dials)


func _combinations(items: Array, count: int) -> Array[Array]:
	if count == 0:
		return [[]]
	var found: Array[Array] = []
	for index: int in range(items.size() - count + 1):
		for rest: Array in _combinations(items.slice(index + 1), count - 1):
			found.append([items[index]] + rest)
	return found


func _permutations(items: Array) -> Array[Array]:
	if items.size() <= 1:
		return [items.duplicate()]
	var found: Array[Array] = []
	for index: int in items.size():
		var rest := items.duplicate()
		rest.remove_at(index)
		for tail: Array in _permutations(rest):
			found.append([items[index]] + tail)
	return found
