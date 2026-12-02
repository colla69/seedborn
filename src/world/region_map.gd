## The planet's surface as a hex grid of regions, the board of chapter 1. Plain data, no nodes.
## Each region is {"id", "biome", "neighbors", "dials"}: dials are the planet's dials with
## the biome's modifiers added, every level kept within the planet's scale.
##
##   var map := RegionMap.generate(world_seed, planet)
##   var home := RegionMap.start_region(world_seed, planet, map)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")

const COLUMNS := 6
const FIRST_UNLOCK_TIER := 1
const ROWS := 5
const AREAS_MIN := 4
const AREAS_MAX := 6

static var _catalog: RefCounted

## In id order: region i sits at column i % COLUMNS, row i / COLUMNS.
var regions: Array[Dictionary] = []


## The draw order below is part of every shared seed: append new draws, never reorder.
static func generate(world_seed: int, planet: Planet) -> RefCounted:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "regions"))
	var biome_of := _grow_areas(rng, possible_biomes(planet))
	var map: RefCounted = load("res://src/world/region_map.gd").new()
	var planet_dials := planet.to_dict()
	for id: int in COLUMNS * ROWS:
		var biome: Dictionary = biome_of[id]
		(
			map
			. regions
			. append(
				{
					"id": id,
					"biome": biome["id"],
					"neighbors": neighbors_of(id),
					"dials": _apply(planet_dials, biome["modifiers"]),
				}
			)
		)
	return map


## The region where most tier 1 traits of the skill tree fit, the first traits the species
## can unlock. The seed of life fits everywhere, so it cannot choose. On a tie, the lowest id.
static func start_region(world_seed: int, planet: Planet, map: RefCounted) -> int:
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	var tree := SkillTree.build(planet, chemistry_id, map)
	var starting := tree.filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == FIRST_UNLOCK_TIER
	)
	var best_id := 0
	var best_fit := -1
	for region: Dictionary in map.regions:
		var dials: Dictionary = region["dials"].duplicate()
		dials[Conditions.CHEMISTRY_DIAL] = chemistry_id
		var fit := (
			starting
			. filter(
				func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
			)
			. size()
		)
		if fit > best_fit:
			best_fit = fit
			best_id = region["id"]
	return best_id


## Every catalog biome whose requires the planet meets, in catalog order.
static func possible_biomes(planet: Planet) -> Array[Dictionary]:
	var dials := planet.to_dict()
	return _shipped_catalog().biomes.filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
	)


## The ids of the hexes next to id, lowest first. Odd rows sit half a hex to the right.
static func neighbors_of(id: int) -> Array[int]:
	var column := id % COLUMNS
	var row := floori(id / float(COLUMNS))
	var shift := row % 2
	var offsets: Array[Vector2i] = [
		Vector2i(-1, 0),
		Vector2i(1, 0),
		Vector2i(shift - 1, -1),
		Vector2i(shift, -1),
		Vector2i(shift - 1, 1),
		Vector2i(shift, 1),
	]
	var found: Array[int] = []
	for offset: Vector2i in offsets:
		var c := column + offset.x
		var r := row + offset.y
		if c >= 0 and c < COLUMNS and r >= 0 and r < ROWS:
			found.append(r * COLUMNS + c)
	found.sort()
	return found


## Seeds 4–6 areas on random hexes, each with its own biome while the planet has enough,
## then grows them one hex at a time, so neighbors tend to share a biome.
static func _grow_areas(rng: SeedRng, possible: Array[Dictionary]) -> Dictionary:
	var biome_of := {}
	var unused_biomes: Array[Dictionary] = possible.duplicate()
	var free_hexes: Array[int] = []
	for id: int in COLUMNS * ROWS:
		free_hexes.append(id)
	for area: int in rng.next_range(AREAS_MIN, AREAS_MAX):
		if unused_biomes.is_empty():
			unused_biomes = possible.duplicate()
		var start: int = free_hexes.pop_at(rng.next_int(free_hexes.size()))
		biome_of[start] = unused_biomes.pop_at(rng.next_int(unused_biomes.size()))
	var is_grown := func(id: int) -> bool: return biome_of.has(id)
	while biome_of.size() < COLUMNS * ROWS:
		var edge: Array[int] = free_hexes.filter(
			func(id: int) -> bool: return neighbors_of(id).any(is_grown)
		)
		var hex: int = edge[rng.next_int(edge.size())]
		var grown: Array[int] = neighbors_of(hex).filter(is_grown)
		biome_of[hex] = biome_of[grown[rng.next_int(grown.size())]]
		free_hexes.erase(hex)
	return biome_of


static func _apply(planet_dials: Dictionary, modifiers: Dictionary) -> Dictionary:
	var dials := planet_dials.duplicate(true)
	for dial: String in modifiers:
		dials[dial] = clampi(dials[dial] + int(modifiers[dial]), Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	return dials


static func _shipped_catalog() -> RefCounted:
	if _catalog == null:
		_catalog = BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH)
		assert(_catalog.errors.is_empty(), str(_catalog.errors))
	return _catalog
