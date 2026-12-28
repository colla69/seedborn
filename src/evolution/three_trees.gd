## The three trees of "Evolution: three trees" in research/concept.md: the paths and their
## traits, the answers to the dangers, the lands and the dangers, as read from
## data/three_trees.json.
##
##   var paths := ThreeTrees.deal(SeedRng.derive(world_seed, "paths"), planet.to_dict())
##   var first: Dictionary = ThreeTrees.trait_at("body", paths["body"][0], 1)
extends RefCounted

const Conditions := preload("res://src/evolution/conditions.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")

## Settled with tools/three_tree_balance.gd: a down of step + 1 killed half the games
## before turn 100, so a trait now lowers by its step alone. A path trait raises its `up` stat by
## step + UP_OVER_STEP, its `also` stat by ALSO_RAISE, and lowers its `down` stat by
## step + DOWN_OVER_STEP. An answer raises its stat by ANSWER_PER_LEVEL for each level.
const UP_OVER_STEP := 1
const ALSO_RAISE := 1
const DOWN_OVER_STEP := 0
const ANSWER_PER_LEVEL := 2

const PATH := "res://data/three_trees.json"
const STEPS := 5
const PATHS_PER_TREE := 3
## How many dealt paths are drawn first from those that need this planet.
const NATIVE_PATHS := 2
const NO_DANGER := ""

static var _data: Dictionary = {}
static var _traits: Dictionary = {}
static var _answers_at: Dictionary = {}
static var _lands: Dictionary = {}
static var _danger_of_event: Dictionary = {}


## Each tree with its pool of paths, each path with its five traits.
static func trees() -> Array:
	return _loaded()["trees"]


static func answers() -> Array:
	return _loaded()["answers"]


static func lands() -> Array:
	return _loaded()["lands"]


static func dangers() -> Array:
	return _loaded()["dangers"]


## A path trait or an answer. A path trait also carries its "tree", "path" and "step".
## For an id it does not know, the trait of part_traits.gd, which has no "path" or "step".
static func trait_by_id(id: String) -> Dictionary:
	_loaded()
	if _traits.has(id):
		return _traits[id]
	return PartTraits.trait_by_id(id)


## Whether id is a path trait or an answer of these trees, not only a trait of the parts.
static func knows(id: String) -> bool:
	_loaded()
	return _traits.has(id)


static func trait_at(tree_id: String, path_id: String, step: int) -> Dictionary:
	for tree: Dictionary in trees():
		if tree["id"] != tree_id:
			continue
		for path: Dictionary in tree["paths"]:
			if path["id"] == path_id:
				return trait_by_id(path["traits"][step - 1]["id"])
	return {}


static func answer(danger: String, tree_id: String, level: int) -> Dictionary:
	_loaded()
	return _answers_at.get(_answer_key(danger, tree_id, level), {})


static func land(biome: String) -> Dictionary:
	_loaded()
	return _lands.get(biome, {})


## The danger an event of data/events.json brings, or NO_DANGER.
static func danger_of_event(event_id: String) -> String:
	_loaded()
	return _danger_of_event.get(event_id, NO_DANGER)


## What a path trait or an answer does to the stats, as stat id to amount.
static func stats(trait_id: String) -> Dictionary:
	var found := trait_by_id(trait_id)
	if found.has("level"):
		return {found["up"]: ANSWER_PER_LEVEL}
	var step: int = found["step"]
	return {
		found["up"]: step + UP_OVER_STEP,
		found["also"]: ALSO_RAISE,
		found["down"]: -(step + DOWN_OVER_STEP),
	}


## Whether the planet meets what the trait itself needs. The need of its path only
## decides the deal.
static func can_grow(trait_id: String, dials: Dictionary) -> bool:
	return Conditions.meets(dials, trait_by_id(trait_id).get("planet", {}))


## Whether the trait changes no stat and gives no ability in the biome.
static func is_useless_in(trait_id: String, biome: String) -> bool:
	return trait_by_id(trait_id).get("useless_in", []).has(biome)


## Whether the trait gives one of the wanted abilities in the biome: the one rule by which
## the region info and the turn hint name a trait that gets the species into a land.
static func gives_in(trait_id: String, wanted: Array, biome: String) -> bool:
	if is_useless_in(trait_id, biome):
		return false
	return (trait_by_id(trait_id).get("abilities", []) as Array).any(wanted.has)


## For each tree, the ids of three paths of its pool in the order they stand in.
## paths_seed must already be derived for the deal.
static func deal(paths_seed: int, dials: Dictionary) -> Dictionary:
	return deal_from(trees(), paths_seed, dials)


## The deal of deal() over any list of trees, so a test can deal from bigger pools.
## First two paths that need this planet, then one more of all others that fit. When
## fewer than two need this planet, paths that grow anywhere fill up; when fewer than
## three fit, paths whose need is not met do. The seed then draws their order.
static func deal_from(tree_list: Array, paths_seed: int, dials: Dictionary) -> Dictionary:
	var dealt := {}
	for tree: Dictionary in tree_list:
		var rng := SeedRng.new(SeedRng.derive(paths_seed, tree["id"]))
		var native: Array[String] = []
		var anywhere: Array[String] = []
		var unmet: Array[String] = []
		for path: Dictionary in tree["paths"]:
			if not path.has("planet"):
				anywhere.append(path["id"])
			elif Conditions.meets(dials, path["planet"]):
				native.append(path["id"])
			else:
				unmet.append(path["id"])
		var chosen: Array[String] = _draw(rng, native, NATIVE_PATHS)
		chosen.append_array(_draw(rng, anywhere, NATIVE_PATHS - chosen.size()))
		var fitting: Array[String] = native.duplicate()
		fitting.append_array(anywhere)
		chosen.append_array(_draw(rng, fitting, PATHS_PER_TREE - chosen.size()))
		chosen.append_array(_draw(rng, unmet, PATHS_PER_TREE - chosen.size()))
		dealt[tree["id"]] = _shuffled(rng, chosen)
	return dealt


## Takes up to count items out of pool, drawn by rng.
static func _draw(rng: SeedRng, pool: Array[String], count: int) -> Array[String]:
	var drawn: Array[String] = []
	while drawn.size() < count and not pool.is_empty():
		drawn.append(pool.pop_at(rng.next_int(pool.size())))
	return drawn


static func _shuffled(rng: SeedRng, items: Array[String]) -> Array[String]:
	var order: Array[String] = items.duplicate()
	for i: int in range(order.size() - 1, 0, -1):
		var j := rng.next_int(i + 1)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	return order


static func _answer_key(danger: String, tree_id: String, level: int) -> String:
	return "%s/%s/%d" % [danger, tree_id, level]


static func _loaded() -> Dictionary:
	if _data.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(data is Dictionary, "%s must hold trees, answers, lands and dangers" % PATH)
		_data = data
		_index()
	return _data


static func _index() -> void:
	for tree: Dictionary in _data["trees"]:
		for path: Dictionary in tree["paths"]:
			var step := 1
			for entry: Dictionary in path["traits"]:
				var path_trait := entry.duplicate()
				path_trait["tree"] = tree["id"]
				path_trait["path"] = path["id"]
				path_trait["step"] = step
				var useless: Array = entry.get("useless_in", []) + path.get("useless_in", [])
				path_trait["useless_in"] = useless
				_traits[entry["id"]] = path_trait
				step += 1
	for entry: Dictionary in _data["answers"]:
		var level := int(entry["level"])
		var found := entry.duplicate()
		found["level"] = level
		_traits[entry["id"]] = found
		_answers_at[_answer_key(entry["danger"], entry["tree"], level)] = found
	for entry: Dictionary in _data["lands"]:
		_lands[entry["biome"]] = entry
	for entry: Dictionary in _data["dangers"]:
		for event_id: String in entry["events"]:
			_danger_of_event[event_id] = entry["id"]
