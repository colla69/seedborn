## The predator kinds in data/predators.json and their places on the map.
extends "res://tests/test_case.gd"

const PredatorMap := preload("res://src/world/predator_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const SEEDS := 30


func test_every_kind_names_known_biomes_and_traits() -> void:
	var biome_ids := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		biome_ids[biome["id"]] = true
	var trait_ids := {}
	for entry: Dictionary in TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH).traits:
		trait_ids[entry["id"]] = true
	var kinds := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
	assert_true(not kinds.is_empty())
	for kind: Dictionary in kinds:
		assert_true(not str(kind.get("name", "")).is_empty(), "%s has a name" % kind["id"])
		assert_true(not kind["biomes"].is_empty(), "%s lives somewhere" % kind["id"])
		assert_true(not kind["protected_by"].is_empty(), "%s can be resisted" % kind["id"])
		for biome: String in kind["biomes"]:
			assert_true(biome_ids.has(biome), "%s: unknown biome %s" % [kind["id"], biome])
		for trait_id: String in kind["protected_by"]:
			assert_true(trait_ids.has(trait_id), "%s: unknown trait %s" % [kind["id"], trait_id])


func test_predators_live_only_in_their_biomes_and_never_where_life_begins() -> void:
	var kinds := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
	var biomes_of := {}
	for kind: Dictionary in kinds:
		biomes_of[kind["id"]] = kind["biomes"]
	var placed_any := false
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, false)
		var map := RegionMap.generate(seed_value, planet)
		var start := RegionMap.start_region(seed_value, planet, map)
		var placed := PredatorMap.place(seed_value, map, start, kinds)
		placed_any = placed_any or not placed.is_empty()
		assert_true(not placed.has(start), "seed %d: none where life begins" % seed_value)
		for region_id: int in placed:
			var biome: String = map.regions[region_id]["biome"]
			var kind: String = placed[region_id]["kind"]
			assert_true(biomes_of[kind].has(biome), "seed %d: %s on %s" % [seed_value, kind, biome])
			assert_eq(placed[region_id]["count"], PredatorMap.START_COUNT)
	assert_true(placed_any, "some seed has predators")


func test_same_seed_places_the_same_predators() -> void:
	var kinds := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
	var planet := PlanetGenerator.generate(21, false)
	var map := RegionMap.generate(21, planet)
	var first := PredatorMap.place(21, map, 0, kinds)
	assert_eq(PredatorMap.place(21, map, 0, kinds), first)
	assert_true(PredatorMap.place(22, map, 0, kinds) != first, "another seed, other predators")
