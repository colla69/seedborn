## For tests of an attack on a rival: the species in SPECIES_REGION with 2,000, one rival,
## the Testlings, in RIVAL_REGION with 1,000. On level lands "fits" fits every region fully,
## and its Toughness, as high as its Cunning, makes its attack and defence scores equal.
## "never" takes half of the fit and all of the Toughness away, so the side with "never"
## fits worse and loses every fight with a side without it. The game plays on the three
## trees, and every region is of the species' home biome, so the species reaches and lives
## everywhere. A test that changes game.unlocked or game.tree calls changed() after it.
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
## A biome no trait opens, for box_in().
const CLOSED := "test_closed"
## Every trait has a kind, which the picture of the creature reads. One that no part and
## no line of the description knows, so the made-up traits add neither.
const KIND := "test_kind"


static func make(species: Array[String], rival: Array[String]) -> RefCounted:
	var plain := GameState.new_game(3, true)
	# Without drift, so the traits that decide the fights stay.
	var game := FitTraits.without_drift(FitTraits.level_lands(plain))
	var fits := FitTraits.full()
	fits["stats"][GUARD] = fits["stats"][FitTraits.CARRIER]
	fits.merge({"id": "fits", "name": "Fits", "kind": KIND, "tier": 1})
	var half: int = floori(GameState.FIT_REFERENCE / 2.0)
	var never := {"id": "never", "name": "Never", "kind": KIND, "tier": 1, "requires": {}}
	never["stats"] = {FitTraits.CARRIER: -half, GUARD: -GameState.FIT_REFERENCE}
	game.tree = [fits, never]
	game.unlocked = species.duplicate()
	game.starting_count = species.size()
	game.evolution_points = 10
	for biome: String in game.opened_by:
		game.opened_by[biome] = ["fits"]
	# On the three trees the species reaches and lives in its home biome without a step,
	# so a map of that biome only is open to it everywhere.
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region: Dictionary in game.region_map.regions:
		region["biome"] = home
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
	changed(game)
	return game


## The three trees keep the species' stats until a change of their own; a test that gives
## the species a trait by hand must clear them.
static func changed(game: RefCounted) -> void:
	game.three._changed()


## Closes every region but SPECIES_REGION and RIVAL_REGION to both kinds, so a rival's
## instinct has no free land and its only way out is the species' region.
static func box_in(game: RefCounted) -> RefCounted:
	game.opened_by[CLOSED] = []
	for region: Dictionary in game.region_map.regions:
		if not [SPECIES_REGION, RIVAL_REGION].has(region["id"]):
			region["biome"] = CLOSED
	return game
