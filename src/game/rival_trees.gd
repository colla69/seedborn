## Rivals grow on the three trees, as in "Groups and dangers" of "Evolution: three trees"
## in research/concept.md: each rival has trees of its own, a ThreeTreeGame owned by its
## index and kept in its entry of game.rivals (see Niche.rival_trees()), so its groups
## meet dangers, fade, move, take harm, get there and live there by the species' code.
## A rival has no points: every
## STEP_SKIPS skips it takes one step or one answer for free. It gets no mutations and
## never takes the Spark of Mind. It lives beside GameState and not in it, since GameState
## is at its limit of lines. Plain data, no nodes; every draw goes through SeedRng.
##
##   RivalTrees.begin(game)  # in GameState.new_game(), once the rivals are made
##   RivalTrees.end_stretch(game)  # in GameState.finish_skip(), beside the species'
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const Bond := preload("res://src/game/bond.gd")
const Niche := preload("res://src/game/niche.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")

const STEP_SKIPS := 6
const PATHS_LABEL := "three_trees_paths:%d"
const START_LABEL := "three_trees_rival:%d"
const STEP_LABEL := "three_trees_rival_step:%d:%d"
## A rival starts with step 1 in at least one and at most this many trees.
const MOST_START_TREES := 2


## On the three trees, gives each rival its trees: the seed of life of the old tree in
## place of its old traits, a deal of paths of its own, step 1 in one or two trees, and its
## first group at home. Does nothing in a game of the old tree.
static func begin(game: RefCounted) -> void:
	if game.three == null:
		return
	var dials: Dictionary = game.planet.to_dict()
	for index: int in game.rivals.size():
		var rival: Dictionary = game.rivals[index]
		var trees: RefCounted = ThreeTreeGame.create(game.world_seed, dials, PATHS_LABEL % index)
		trees.owner = index
		rival["traits"] = [ThreeTreeGame.ROOT_ID] as Array[String]
		rival[Niche.RIVAL_TREES] = trees
		trees.groups.settle(game.region_map.regions[rival["home"]]["biome"])
		_first_steps(game, index)


## The rival's ThreeTreeGame, or null in a game of the old tree.
static func of(game: RefCounted, index: int) -> RefCounted:
	return Niche.rival_trees(game, index)


## Once per skip, after the species' end_stretch(): each living rival's groups meet their
## dangers, and a rival whose skip has come, (turn + index) % STEP_SKIPS == 0, grows.
static func end_stretch(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		var trees := of(game, index)
		if trees == null or game.rivals[index]["populations"].is_empty():
			continue
		trees.end_stretch(game)
		if (game.turn + index) % STEP_SKIPS == 0:
			grow(game, index)


## The rival takes one thing for free and returns its id, or "" when nothing is open: an
## open answer of its biggest group that has one, or else an open step of a tree, drawn
## with weight_of().
static func grow(game: RefCounted, index: int) -> String:
	var trees := of(game, index)
	var rng := SeedRng.new(SeedRng.derive(game.world_seed, STEP_LABEL % [index, game.turn]))
	var biome := _biggest_asking(game, trees)
	if biome != ThreeTreeGame.NO_BIOME:
		var answer: String = rng.pick(_open_answers(trees, biome))
		trees.unlock(game, answer, biome)
		return answer
	var steps := _open_steps(trees)
	if steps.is_empty():
		return ""
	var weights: Array[int] = []
	for step_id: String in steps:
		weights.append(weight_of(game, index, step_id))
	var picked := _weighted(rng, steps, weights)
	trees.unlock(game, picked, ThreeTreeGame.NO_BIOME)
	return picked


## How much the step raises the rival's growth fit in its home region, at least 1.
static func weight_of(game: RefCounted, index: int, step_id: String) -> int:
	var home: int = game.rivals[index]["home"]
	if ThreeTrees.is_useless_in(step_id, game.region_map.regions[home]["biome"]):
		return 1
	var stats: Dictionary = Bond.rival_region_stats(game, index, home).duplicate()
	var changes := ThreeTrees.stats(step_id)
	for stat: String in changes:
		stats[stat] = stats.get(stat, 0) + changes[stat]
	var after := SituationFit.growth(game, game.rival_traits(index), stats, home)
	return maxi(1, after - game.rival_fit(index, home))


## The names of the rival's traits for its info: those of the old tree, such as the seed
## of life, then its trees' and the answers of its group in the biome.
static func trait_names(game: RefCounted, index: int, biome: String) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in game.rival_traits(index):
		names.append(entry["name"])
	var trees := of(game, index)
	if trees == null:
		return names
	for trait_id: String in trees.growth.held():
		names.append(trees.name_of(trait_id))
	for found: Dictionary in ThreeTrees.answers():
		if int(found["level"]) <= trees.groups.held_level(biome, found["danger"], found["tree"]):
			names.append(found["name"])
	return names


## Step 1 in one or two trees, drawn with START_LABEL, each an open first step of its
## tree.
static func _first_steps(game: RefCounted, index: int) -> void:
	var trees := of(game, index)
	var rng := SeedRng.new(SeedRng.derive(game.world_seed, START_LABEL % index))
	var tree_ids: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		tree_ids.append(tree["id"])
	for _tree: int in rng.next_range(1, MOST_START_TREES):
		var tree_id: String = rng.pick(tree_ids)
		tree_ids.erase(tree_id)
		var open: Array[String] = []
		for choice: Dictionary in trees.growth.choices(tree_id):
			if choice["open"]:
				open.append(choice["id"])
		if not open.is_empty():
			trees.unlock(game, rng.pick(open), ThreeTreeGame.NO_BIOME)


## The biome of the rival's group with the most members among those with an open offer,
## the first in id order on a tie, or NO_BIOME.
static func _biggest_asking(game: RefCounted, trees: RefCounted) -> String:
	var sizes := {}
	var held: Dictionary = game.rivals[trees.owner]["populations"]
	for region_id: int in held:
		var biome: String = game.region_map.regions[region_id]["biome"]
		sizes[biome] = sizes.get(biome, 0) + held[region_id]
	var best := ThreeTreeGame.NO_BIOME
	for biome: String in trees.held_biomes(game):
		if _open_answers(trees, biome).is_empty():
			continue
		if best == ThreeTreeGame.NO_BIOME or sizes[biome] > sizes[best]:
			best = biome
	return best


static func _open_answers(trees: RefCounted, biome: String) -> Array[String]:
	var ids: Array[String] = []
	for offer: Dictionary in trees.groups.offers(biome):
		if offer["open"]:
			ids.append(offer["trait"])
	return ids


## The open next steps of the three trees, the trees in their order.
static func _open_steps(trees: RefCounted) -> Array[String]:
	var ids: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for choice: Dictionary in trees.growth.choices(tree["id"]):
			if choice["open"]:
				ids.append(choice["id"])
	return ids


static func _weighted(rng: SeedRng, ids: Array[String], weights: Array[int]) -> String:
	var total := 0
	for weight: int in weights:
		total += weight
	var roll := rng.next_int(total)
	for at: int in ids.size():
		if roll < weights[at]:
			return ids[at]
		roll -= weights[at]
	return ids.back()
