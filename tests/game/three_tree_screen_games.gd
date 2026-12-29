## Games on the part trees for the tests of the tree screen: nothing taken, and one with
## an offer.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")

const SEED := 42
const RICH := 100000


static func fresh() -> RefCounted:
	return GameState.new_game(SEED, true)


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
				taken = game.three.unlock(game, choice["id"], "", choice["part"])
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
