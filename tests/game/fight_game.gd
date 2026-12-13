## For tests of an attack on a rival: the species in SPECIES_REGION with 2,000, one rival,
## the Testlings, in RIVAL_REGION with 1,000. On level lands "fits" fits every region fully,
## and its Toughness, as high as its Cunning, makes its attack and defence scores equal.
## "never" takes half of the fit and all of the Toughness away, so the side with "never"
## fits worse and loses every fight with a side without it. Every biome is open to "fits".
##
##   var game := FightGame.make(["fits", "never"], ["fits"])  # the species would lose
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

## Neighbours on every map: region 1 is next to region 0 in the same row.
const SPECIES_REGION := 0
const RIVAL_REGION := 1
## Weighs 3 in defence and 1 in attack, the other way round from FitTraits.CARRIER.
const GUARD := "toughness"


static func make(species: Array[String], rival: Array[String]) -> RefCounted:
	# Without drift, so the traits that decide the fights stay.
	var game := FitTraits.without_drift(FitTraits.level_lands(GameState.new_game(3, true)))
	var fits := FitTraits.full()
	fits["stats"][GUARD] = fits["stats"][FitTraits.CARRIER]
	fits.merge({"id": "fits", "name": "Fits", "tier": 1})
	var half: int = floori(GameState.FIT_REFERENCE / 2.0)
	var never := {"id": "never", "name": "Never", "tier": 1, "requires": {}}
	never["stats"] = {FitTraits.CARRIER: -half, GUARD: -GameState.FIT_REFERENCE}
	game.tree = [fits, never]
	game.unlocked = species.duplicate()
	game.starting_count = species.size()
	game.evolution_points = 10
	for biome: String in game.opened_by:
		game.opened_by[biome] = ["fits"]
	game.populations = {SPECIES_REGION: 2000}
	# No planet event, so none hits the two regions and stops a fight.
	game.events = []
	game.rivals = (
		[
			{
				"name": "Testlings",
				"traits": rival,
				"home": RIVAL_REGION,
				"populations": {RIVAL_REGION: 1000}
			}
		]
		as Array[Dictionary]
	)
	return game
