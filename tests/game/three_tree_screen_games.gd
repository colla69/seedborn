## Games on the three trees for the tests of the three-tree screen: nothing taken, all
## trees grown to the top with a side branch on each step, and one with an offer.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const SEED := 42
const RICH := 100000
const DANGERS: Array[String] = ["hunters", "storm", "cold", "heat", "famine"]


static func fresh() -> RefCounted:
	return GameState.new_game_on_paths(SEED, true)


## Every tree at step 5, and the home group holding an answer of every danger on every
## tree, so each step has a side branch.
static func grown() -> RefCounted:
	var game := fresh()
	game.evolution_points = RICH
	for tree: Dictionary in ThreeTrees.trees():
		grow(game, tree["id"], ThreeTrees.STEPS)
	var home := home_biome(game)
	for danger: String in DANGERS:
		bring(game, home, danger, DANGERS)
		for tree: Dictionary in ThreeTrees.trees():
			var answer := ThreeTrees.answer(danger, tree["id"], 1)
			var taken: bool = game.three.unlock(game, answer["id"], home)
			assert(taken, answer["id"])
	game.evolution_points = RICH
	return game


## One step on the body tree and hunters in the home land: the body tree has an offer.
static func offered() -> RefCounted:
	var game := fresh()
	game.evolution_points = RICH
	grow(game, "body", 1)
	bring(game, home_biome(game), "hunters", ["hunters"])
	return game


## Takes the first open choice of the tree until it has steps steps.
static func grow(game: RefCounted, tree_id: String, steps: int) -> void:
	while game.three.growth.height(tree_id) < steps:
		var taken := false
		for choice: Dictionary in game.three.growth.choices(tree_id):
			if choice["open"]:
				taken = game.three.unlock(game, choice["id"], "")
				break
		assert(taken, "%s cannot grow" % tree_id)


## Ends a stretch in which the danger came to the biome, with present there too.
static func bring(game: RefCounted, biome: String, danger: String, present: Array) -> void:
	game.three.groups.end_stretch({biome: present}, {biome: [danger]}, game.three.places(), {})


static func home_biome(game: RefCounted) -> String:
	return game.region_map.regions[game.start_region]["biome"]


## Puts some of the species in a region of another biome and settles its group there.
static func settle_elsewhere(game: RefCounted) -> String:
	var home := home_biome(game)
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			game.populations[region["id"]] = 100
			game.three.groups.settle(region["biome"])
			return region["biome"]
	return home
