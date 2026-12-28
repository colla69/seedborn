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
const CreatureForm := preload("res://src/evolution/creature_form.gd")

const STEP_SKIPS := 6
const PATHS_LABEL := "three_trees_paths:%d"
const START_LABEL := "three_trees_rival:%d"
const STEP_LABEL := "three_trees_rival_step:%d:%d"
const PLAN_LABEL := "part_trees_rival_plan:%d"
## A rival starts with step 1 in at least one and at most this many trees.
const MOST_START_TREES := 2


## Gives each rival its traits, only the seed of life, and its trees: a deal of paths of
## its own, step 1 in one or two trees, and its first group at home. When the species
## grows on the parts of the animal, so does each rival, from a body plan of its own,
## with one open trait in one or two trees.
static func begin(game: RefCounted) -> void:
	var dials: Dictionary = game.planet.to_dict()
	var on_parts := ThreeTreeGame.has_parts(game.three)
	for index: int in game.rivals.size():
		var rival: Dictionary = game.rivals[index]
		var plan := ThreeTreeGame.NO_PLAN
		if on_parts:
			var plan_rng := SeedRng.new(SeedRng.derive(game.world_seed, PLAN_LABEL % index))
			plan = plan_rng.pick(CreatureForm.PLANS)
		var trees: RefCounted = ThreeTreeGame.create(
			game.world_seed, dials, PATHS_LABEL % index, plan
		)
		trees.owner = index
		rival["traits"] = [ThreeTreeGame.ROOT_ID] as Array[String]
		rival[Niche.RIVAL_TREES] = trees
		trees.groups.settle(game.region_map.regions[rival["home"]]["biome"])
		_first_steps(game, index)


## The rival's ThreeTreeGame.
static func of(game: RefCounted, index: int) -> RefCounted:
	return Niche.rival_trees(game, index)


## Once per skip, after the species' end_stretch(): each living rival's groups meet their
## dangers, and a rival whose skip has come, (turn + index) % STEP_SKIPS == 0, grows.
static func end_stretch(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		var trees := of(game, index)
		if game.rivals[index]["populations"].is_empty():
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
	var steps := _open_choices(game, trees)
	if steps.is_empty():
		return ""
	var weights: Array[int] = []
	for step: Dictionary in steps:
		weights.append(weight_of(game, index, step["id"], step.get("replaces", "")))
	var picked: Dictionary = steps[_weighted(rng, weights)]
	trees.unlock(game, picked["id"], ThreeTreeGame.NO_BIOME, picked.get("part", ""))
	return picked["id"]


## How much the step raises the rival's growth fit in its home region, at least 1. A trait
## that takes the place of replaced counts by the difference between the two.
static func weight_of(game: RefCounted, index: int, step_id: String, replaced := "") -> int:
	var home: int = game.rivals[index]["home"]
	var biome: String = game.region_map.regions[home]["biome"]
	var growth: RefCounted = of(game, index).growth
	if growth.is_useless_in(step_id, biome):
		return 1
	var stats: Dictionary = Bond.rival_region_stats(game, index, home).duplicate()
	var changes: Dictionary = growth.stats_of(step_id).duplicate()
	if replaced != "" and not growth.is_useless_in(replaced, biome):
		var lost: Dictionary = growth.stats_of(replaced)
		for stat: String in lost:
			changes[stat] = changes.get(stat, 0) - lost[stat]
	for stat: String in changes:
		stats[stat] = stats.get(stat, 0) + changes[stat]
	var after := SituationFit.growth(game, game.rival_traits(index), stats, home)
	return maxi(1, after - game.rival_fit(index, home))


## The names of the rival's traits for its info: its held traits, such as the seed of
## life, then its trees' and the answers of its group in the biome.
static func trait_names(game: RefCounted, index: int, biome: String) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in game.rival_traits(index):
		names.append(entry["name"])
	var trees := of(game, index)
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
		var open: Array[Dictionary] = []
		for choice: Dictionary in trees.growth.choices(tree_id):
			if choice["open"]:
				open.append(choice)
		if not open.is_empty():
			var picked: Dictionary = rng.pick(open)
			trees.unlock(game, picked["id"], ThreeTreeGame.NO_BIOME, picked.get("part", ""))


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


## The ids of the open next steps of the three trees, the trees in their order.
static func _open_steps(trees: RefCounted) -> Array[String]:
	var ids: Array[String] = []
	for choice: Dictionary in _choices(trees):
		ids.append(choice["id"])
	return ids


## The open choices of the three trees, the trees in their order. On the parts of the
## animal, without those that would shut the rival out of a land where a group of it
## lives and is at home now, by getting there or living there.
static func _open_choices(game: RefCounted, trees: RefCounted) -> Array[Dictionary]:
	if not ThreeTreeGame.has_parts(trees):
		return _choices(trees)
	var biomes: Array[String] = []
	for biome: String in trees.held_biomes(game):
		if _keeps(biome, game, trees):
			biomes.append(biome)
	var kept: Array[Dictionary] = []
	for choice: Dictionary in _choices(trees):
		var keeps_all := func() -> bool: return biomes.all(_keeps.bind(game, trees))
		if trees.try_with(trees, choice["id"], ThreeTreeGame.NO_BIOME, keeps_all, choice["part"]):
			kept.append(choice)
	return kept


static func _choices(trees: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for tree: Dictionary in ThreeTrees.trees():
		for choice: Dictionary in trees.growth.choices(tree["id"]):
			if choice["open"]:
				found.append(choice)
	return found


static func _keeps(biome: String, game: RefCounted, trees: RefCounted) -> bool:
	return trees.reaches(game, biome) and trees.lives_in(game, biome)


## The index drawn, each with the chance of its weight.
static func _weighted(rng: SeedRng, weights: Array[int]) -> int:
	var total := 0
	for weight: int in weights:
		total += weight
	var roll := rng.next_int(total)
	for at: int in weights.size():
		if roll < weights[at]:
			return at
		roll -= weights[at]
	return weights.size() - 1
