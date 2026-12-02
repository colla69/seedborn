## The predators of a world: the handmade kinds of data/predators.json, and where they live
## on the region map, from the seed. Plain data, no nodes. A kind lists the "biomes" it
## lives in and the traits, "protected_by", that make it eat less of the species.
##
##   var kinds := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
##   var placed := PredatorMap.place(world_seed, region_map, start_region, kinds)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")

const DEFAULT_PATH := "res://data/predators.json"
## The chance, in percent, that a region where some kind lives gets predators.
const PLACE_PERCENT := 35
## Predators in a region at the start of a game.
const START_COUNT := 3


## The kinds in file order, or an empty list when the file cannot be read.
static func load_kinds(path: String) -> Array[Dictionary]:
	var kinds: Array[Dictionary] = []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array:
		push_error("%s is not a list of predators" % path)
		return kinds
	for entry: Variant in data:
		kinds.append(entry)
	return kinds


## Region id → {"kind": String, "count": START_COUNT} for each region that gets predators.
## The region where life begins gets none, so the species has a first turn in peace.
## The draw order below is part of every shared seed: append new draws, never reorder.
static func place(
	world_seed: int, region_map: RefCounted, start_region: int, kinds: Array[Dictionary]
) -> Dictionary:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "predators"))
	var placed := {}
	for region: Dictionary in region_map.regions:
		var roll := rng.next_int(100)
		var living := kinds.filter(
			func(kind: Dictionary) -> bool: return kind["biomes"].has(region["biome"])
		)
		if living.is_empty() or region["id"] == start_region or roll >= PLACE_PERCENT:
			continue
		var kind: Dictionary = rng.pick(living)
		placed[region["id"]] = {"kind": kind["id"], "count": START_COUNT}
	return placed
