## For tests of an attack on a rival: the species in SPECIES_REGION with 20, one rival,
## the Testlings, in RIVAL_REGION with 10. "fits" fits every region, "never" none, so the
## side with more "never" fits worse. Every biome is open to "fits".
##
##   var game := FightGame.make(["fits", "never"], ["fits"])  # the species would lose
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")

const NEVER_MET := {"light": {"min": 5}}
## Region 1 of the 6-wide map neighbors 0, 2, 6 and 7.
const SPECIES_REGION := 0
const RIVAL_REGION := 1


static func make(species: Array[String], rival: Array[String]) -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = [
		{"id": "fits", "name": "Fits", "tier": 1, "requires": {}},
		{"id": "never", "name": "Never", "tier": 1, "requires": NEVER_MET},
	]
	game.unlocked = species.duplicate()
	game.starting_count = species.size()
	game.evolution_points = 10
	for biome: String in game.opened_by:
		game.opened_by[biome] = ["fits"]
	game.populations = {SPECIES_REGION: 20}
	game.rivals = (
		[
			{
				"name": "Testlings",
				"traits": rival,
				"home": RIVAL_REGION,
				"populations": {RIVAL_REGION: 10}
			}
		]
		as Array[Dictionary]
	)
	return game
