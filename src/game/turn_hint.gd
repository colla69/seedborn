## The map screen's hints: whether the species can evolve now, and which trait opens a
## way out of a closed-in home. Plain data, so it is tested headless.
##
##   var badge_shown := TurnHint.can_evolve(game)
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")


## True when the species can unlock at least one tree entry now: the badge on Evolve.
static func can_evolve(game: RefCounted) -> bool:
	return game.tree.any(
		func(entry: Dictionary) -> bool:
			return game.node_state(entry["id"]) == GameState.NodeState.CAN_UNLOCK
	)


## While every neighbour of the region is closed: the tree entry of the first trait, in
## tree order, that opens one of them and that the species can unlock now. Empty once a
## neighbour is open, or when no such trait can be unlocked yet.
static func way_out(game: RefCounted, region_id: int) -> Dictionary:
	var neighbors: Array = game.region_map.regions[region_id]["neighbors"]
	if neighbors.any(game.is_open):
		return {}
	var biomes := {}
	for neighbor: int in neighbors:
		biomes[game.region_map.regions[neighbor]["biome"]] = true
	for entry: Dictionary in game.tree:
		var opens_one := biomes.keys().any(
			func(biome_id: String) -> bool:
				return TraitEffects.openers(game.tree, game.opened_by, biome_id).has(entry["id"])
		)
		if opens_one and game.can_unlock(entry["id"]) == "":
			return entry
	return {}
