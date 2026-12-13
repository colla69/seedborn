extends "res://tests/test_case.gd"

const RegionMap := preload("res://src/world/region_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")

## Tests the game's own map size, not the small map of the other tests.
const FULL_MAP := true
const MIN_SHARE := 0.02
## Only wild planets can have these biomes.
const WILD_ONLY: Array[String] = ["lava_field", "dust_desert"]


func test_regions_carry_their_layers() -> void:
	var map := RegionMap.generate(42, PlanetGenerator.generate(42, true))
	for region: Dictionary in map.regions:
		for layer: String in ["height", "warmth", "wetness"]:
			var value: float = region[layer]
			assert_true(value >= 0.0 and value <= 1.0, "%s %s" % [layer, value])


func test_no_ice_on_the_equator_when_warm() -> void:
	var equator: Array[int] = [floori(RegionMap.ROWS / 2.0) - 1, floori(RegionMap.ROWS / 2.0)]
	for temperature: int in [2, 3, 4]:
		var planet := _planet(temperature, "water")
		for world_seed: int in 10:
			var map := RegionMap.generate(world_seed, planet)
			for row: int in equator:
				for column: int in RegionMap.COLUMNS:
					var biome: String = map.regions[row * RegionMap.COLUMNS + column]["biome"]
					assert_true(biome != "ice_sheet", "seed %d row %d" % [world_seed, row])


func test_no_sea_without_liquid() -> void:
	var planet := _planet(2, "none")
	for world_seed: int in 10:
		for region: Dictionary in RegionMap.generate(world_seed, planet).regions:
			var biome: String = region["biome"]
			assert_true(biome != "open_sea" and biome != "shallows", "seed %d" % world_seed)


## Mild planets must show each biome they can have. Wild planets are checked for the
## biomes only they can have: their ice or lava rightly covers some of the others.
func test_each_possible_biome_covers_two_percent_on_most_seeds() -> void:
	for mild: bool in [true, false]:
		var possible := {}
		var short := {}
		for world_seed: int in range(1, 51):
			var planet := PlanetGenerator.generate(world_seed, mild)
			var map := RegionMap.generate(world_seed, planet)
			var counts := {}
			for region: Dictionary in map.regions:
				counts[region["biome"]] = counts.get(region["biome"], 0) + 1
			for entry: Dictionary in RegionMap.possible_biomes(planet):
				var biome: String = entry["id"]
				possible[biome] = possible.get(biome, 0) + 1
				if counts.get(biome, 0) < MIN_SHARE * map.regions.size():
					short[biome] = short.get(biome, 0) + 1
		for biome: String in possible:
			if mild or WILD_ONLY.has(biome):
				var misses: int = short.get(biome, 0)
				assert_true(misses <= 5, "mild %s %s short on %d seeds" % [mild, biome, misses])


func test_map_layers_draw_only_through_seed_rng() -> void:
	var text := FileAccess.get_file_as_string("res://src/world/map_layers.gd")
	for word: String in ["randf", "randi", "RandomNumberGenerator"]:
		assert_true(not text.contains(word), word)


func _planet(temperature: int, liquid: String) -> Planet:
	var planet := Planet.new()
	planet.temperature = temperature
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 2
	planet.atmosphere = 2
	planet.liquid = liquid
	planet.geology = ["iron", "crystal"]
	return planet
