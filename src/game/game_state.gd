## One game of chapter 1: the world from a seed, and the species' populations on the
## region map, which grow or shrink each turn. Plain data, no nodes, no randomness after
## new_game(), so the same game and the same choices always give the same state.
##
##   var game := GameState.new_game(42, true)
##   game.end_turn()
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

# First guesses, to tune by play.
const START_POPULATION := 10
const MAX_POPULATION := 100
const FIT_MAX := 100
## At this fit or above a population grows, below it shrinks.
const GROWTH_FIT := 50
## Growth per turn is size * (fit - GROWTH_OFFSET) / 100.
const GROWTH_OFFSET := 40
## Shrinkage per turn is size * (SHRINK_OFFSET - fit) / 100.
const SHRINK_OFFSET := 60
const MIN_CHANGE := 1
## Each turn adds BASE_POINTS plus one point for each region held as a base.
const BASE_POINTS := 2
## Each turn, a population below GROWTH_FIT that survives its loss adds
## size * (GROWTH_FIT - fit) / 100 / PRESSURE_DIVISOR pressure points.
const PRESSURE_DIVISOR := 3
## Evolution points one spread costs.
const SPREAD_COST := 3
## A region needs at least this population to send half of it to a neighbor.
const SPREAD_MIN_POPULATION := 4

var world_seed: int
var mild: bool
var planet: Planet
var region_map: RefCounted
var chemistry: Dictionary
var traits: Array = []
var turn: int = 1
var evolution_points: int = 0
## What the last end_turn() added, so the player can learn the rule.
var last_base_points: int = 0
var last_regions_held: int = 0
var last_pressure_points: int = 0
## Region id → population size.
var populations: Dictionary = {}


static func new_game(seed_value: int, is_mild: bool) -> RefCounted:
	var game: RefCounted = load("res://src/game/game_state.gd").new()
	game.world_seed = seed_value
	game.mild = is_mild
	game.planet = PlanetGenerator.generate(seed_value, is_mild)
	game.region_map = RegionMap.generate(seed_value, game.planet)
	game.chemistry = ChemistryPicker.chemistry(seed_value, game.planet)
	game.traits = TraitPicker.starting_traits(seed_value, game.planet, game.chemistry["id"])
	var start := RegionMap.start_region(seed_value, game.planet, game.region_map)
	game.populations[start] = START_POPULATION
	return game


func end_turn() -> void:
	var pressure := 0
	for region_id: int in populations.keys():
		var size: int = populations[region_id]
		var region_fit := fit(region_id)
		var next := mini(size + _change(size, region_fit), MAX_POPULATION)
		if next <= 0:
			populations.erase(region_id)
			continue
		populations[region_id] = next
		if region_fit < GROWTH_FIT:
			pressure += floori(_percent(next, GROWTH_FIT - region_fit) / float(PRESSURE_DIVISOR))
	last_regions_held = populations.size()
	last_base_points = BASE_POINTS + last_regions_held
	last_pressure_points = pressure
	evolution_points += last_base_points + last_pressure_points
	turn += 1


## Moves half of from_id's population, rounded down, into the neighbor to_id and pays
## SPREAD_COST. Returns false and changes nothing when can_spread() says no.
func spread(from_id: int, to_id: int) -> bool:
	if not can_spread(from_id, to_id):
		return false
	var moving: int = floori(populations[from_id] / 2.0)
	populations[from_id] -= moving
	populations[to_id] = mini(populations.get(to_id, 0) + moving, MAX_POPULATION)
	evolution_points -= SPREAD_COST
	return true


func can_spread(from_id: int, to_id: int) -> bool:
	return (
		populations.get(from_id, 0) >= SPREAD_MIN_POPULATION
		and evolution_points >= SPREAD_COST
		and region_map.regions[from_id]["neighbors"].has(to_id)
	)


## The share of the species' traits whose requires the region meets, from 0 to FIT_MAX.
## A species with no traits fits nowhere.
func fit(region_id: int) -> int:
	if traits.is_empty():
		return 0
	var dials: Dictionary = region_map.regions[region_id]["dials"].duplicate()
	dials[Conditions.CHEMISTRY_DIAL] = chemistry["id"]
	var met := traits.filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
	)
	return floori(met.size() * FIT_MAX / float(traits.size()))


func total_population() -> int:
	var total := 0
	for size: int in populations.values():
		total += size
	return total


func _change(size: int, region_fit: int) -> int:
	if region_fit >= GROWTH_FIT:
		return maxi(_percent(size, region_fit - GROWTH_OFFSET), MIN_CHANGE)
	return -maxi(_percent(size, SHRINK_OFFSET - region_fit), MIN_CHANGE)


static func _percent(size: int, percent: int) -> int:
	return floori(size * percent / 100.0)
