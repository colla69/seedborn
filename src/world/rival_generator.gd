## The native rival species of a planet, grown from the same seed as the player's species.
## Plain data, no nodes. Each rival is {"name", "home", "populations"}: home is the region it
## starts in, at least MIN_HOME_STEPS from the species' first region; populations maps
## region id → size. RivalTrees.begin() then gives each rival its traits and its own three
## trees.
##
##   var rivals := RivalGenerator.generate(world_seed, region_map, start_region)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")

const MIN_RIVALS := 1
const MAX_RIVALS := 3
## A bigger map gets more rivals: the count is drawn between one per HEXES_PER_MIN_RIVAL
## regions and one per HEXES_PER_MAX_RIVAL, never below MIN_RIVALS and MAX_RIVALS.
const HEXES_PER_MIN_RIVAL := 640
const HEXES_PER_MAX_RIVAL := 320
const START_POPULATION := 10 * PopulationScale.POPULATION_SCALE
## The fewest steps over neighbors from the species' first region to a rival's home, so a
## rival does not start next door on the big map.
const MIN_HOME_STEPS := 8
## The fewest steps on a map too small for MIN_HOME_STEPS: not the first region, nor next
## to it.
const SMALL_MAP_HOME_STEPS := 2
const NAME_STARTS: Array[String] = [
	"Vel", "Ossa", "Kir", "Mau", "Thren", "Ula", "Zor", "Pell", "Quo", "Ny", "Brask", "Ilu"
]
const NAME_ENDS: Array[String] = [
	"kari", "vex", "lith", "mora", "dun", "sith", "pax", "rune", "ola", "grim", "tal", "ess"
]


## The draw order below is part of every shared seed: append new draws, never reorder.
static func generate(
	world_seed: int, region_map: RefCounted, start_region: int
) -> Array[Dictionary]:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "rivals"))
	var rivals: Array[Dictionary] = []
	var taken: Array[int] = []
	var names: Array[String] = []
	var regions: int = region_map.regions.size()
	var fewest := maxi(MIN_RIVALS, floori(regions / float(HEXES_PER_MIN_RIVAL)))
	var most := maxi(MAX_RIVALS, floori(regions / float(HEXES_PER_MAX_RIVAL)))
	for _index: int in rng.next_range(fewest, most):
		var candidates := _homes(region_map, start_region, taken)
		if candidates.is_empty():
			break
		var home: int = candidates[rng.next_int(candidates.size())]
		taken.append(home)
		var rival_name := _name(rng, names)
		names.append(rival_name)
		rivals.append({"name": rival_name, "home": home, "populations": {home: START_POPULATION}})
	return rivals


## Regions at least MIN_HOME_STEPS from the species' first region and not yet taken, where
## a neighbor shares the biome, so the rival has room to spread. When no region has one,
## any far one that is free. A map too small to have a free region that far, as in the
## tests, takes SMALL_MAP_HOME_STEPS instead.
static func _homes(region_map: RefCounted, start_region: int, taken: Array[int]) -> Array[int]:
	var steps := _steps_from(start_region, region_map)
	var min_steps := MIN_HOME_STEPS
	if not steps.keys().any(
		func(id: int) -> bool: return steps[id] >= MIN_HOME_STEPS and not taken.has(id)
	):
		min_steps = SMALL_MAP_HOME_STEPS
	var far: Array[int] = []
	var roomy: Array[int] = []
	for region: Dictionary in region_map.regions:
		var id: int = region["id"]
		if steps.get(id, 0) < min_steps or taken.has(id):
			continue
		far.append(id)
		var biome: String = region["biome"]
		var same_biome_neighbor: bool = region["neighbors"].any(
			func(other: int) -> bool: return region_map.regions[other]["biome"] == biome
		)
		if same_biome_neighbor:
			roomy.append(id)
	return roomy if not roomy.is_empty() else far


## Region id → its fewest steps over neighbors from start.
static func _steps_from(start: int, region_map: RefCounted) -> Dictionary:
	var steps := {start: 0}
	var queue: Array[int] = [start]
	var index := 0
	while index < queue.size():
		var id := queue[index]
		index += 1
		for other: int in region_map.regions[id]["neighbors"]:
			if not steps.has(other):
				steps[other] = steps[id] + 1
				queue.append(other)
	return steps


## A made-up name of two parts that no other rival of this planet has.
static func _name(rng: SeedRng, used: Array[String]) -> String:
	var candidate := ""
	while candidate.is_empty() or used.has(candidate):
		candidate = (
			"%s%s"
			% [
				NAME_STARTS[rng.next_int(NAME_STARTS.size())],
				NAME_ENDS[rng.next_int(NAME_ENDS.size())]
			]
		)
	return candidate
