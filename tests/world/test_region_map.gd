# gdlint: disable=max-public-methods
extends "res://tests/test_case.gd"

const RegionMap := preload("res://src/world/region_map.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

## Tests the game's own map size, not the small map of the other tests.
const FULL_MAP := true
const SEED_COUNT := 10
const POLE_ROWS := 4


func test_same_seed_gives_same_map() -> void:
	var planet := PlanetGenerator.generate(42, false)
	assert_eq(RegionMap.generate(42, planet).regions, RegionMap.generate(42, planet).regions)


func test_biome_regions_names_every_biome_once_with_its_first_region() -> void:
	var planet := PlanetGenerator.generate(7, true)
	var map: RefCounted = RegionMap.generate(7, planet)
	var first := {}
	for region: Dictionary in map.regions:
		if not first.has(region["biome"]):
			first[region["biome"]] = region["id"]
	assert_true(first.size() > 1, "one biome only")
	assert_eq(map.biome_regions(), first)
	map.regions[0]["biome"] = "made_up_biome"
	map.forget_biomes()
	assert_eq(map.biome_regions()["made_up_biome"], 0)


func test_maps_depend_on_the_seed() -> void:
	var planet := PlanetGenerator.generate(1, true)
	var seen := {}
	for world_seed: int in 20:
		seen[str(_biomes(RegionMap.generate(world_seed, planet)))] = true
	assert_true(seen.size() > 1, "20 seeds gave one map")


func test_grid_has_2560_regions_with_symmetric_neighbors() -> void:
	var map := RegionMap.generate(3, PlanetGenerator.generate(3, false))
	assert_eq(map.regions.size(), 2560)
	for region: Dictionary in map.regions:
		var neighbors: Array[int] = region["neighbors"]
		assert_true(neighbors.size() == 5 or neighbors.size() == 6, str(neighbors))
		for other: int in neighbors:
			assert_true(other != region["id"], str(region["id"]))
			assert_true(map.regions[other]["neighbors"].has(region["id"]), str(region["id"]))


func test_the_map_wraps_east_to_west() -> void:
	assert_eq(RegionMap.neighbors_of(64), [0, 1, 65, 127, 128, 129] as Array[int])
	assert_eq(RegionMap.neighbors_of(127), [0, 63, 64, 126, 128, 191] as Array[int])


func test_a_pole_hex_neighbours_the_hex_half_way_round() -> void:
	assert_eq(RegionMap.neighbors_of(0), [1, 32, 63, 64, 127] as Array[int])
	assert_eq(RegionMap.neighbors_of(2559), [2432, 2495, 2496, 2527, 2558] as Array[int])


func test_no_neighbour_across_top_and_bottom() -> void:
	for id: int in RegionMap.COLUMNS * RegionMap.ROWS:
		var row := floori(id / float(RegionMap.COLUMNS))
		for other: int in RegionMap.neighbors_of(id):
			var other_row := floori(other / float(RegionMap.COLUMNS))
			assert_true(absi(other_row - row) <= 1, "%d next to %d" % [id, other])


func test_every_map_follows_the_rules() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var map := RegionMap.generate(world_seed, planet)
			var label := "seed %d mild %s" % [world_seed, mild]
			var possible := RegionMap.possible_biomes(planet).map(
				func(entry: Dictionary) -> String: return entry["id"]
			)
			var biomes := _biomes(map)
			assert_true(biomes.size() >= 3, "%s: biomes %s" % [label, biomes])
			for region: Dictionary in map.regions:
				assert_true(possible.has(region["biome"]), "%s: %s" % [label, region["biome"]])
				for dial: String in Planet.LEVEL_DIALS:
					var level: int = region["dials"][dial]
					assert_true(level >= Planet.LEVEL_MIN and level <= Planet.LEVEL_MAX, label)


func test_neighbors_tend_to_share_a_biome() -> void:
	var shared := 0
	var pairs := 0
	for world_seed: int in 5:
		var map := RegionMap.generate(world_seed, PlanetGenerator.generate(world_seed, true))
		for region: Dictionary in map.regions:
			for other: int in region["neighbors"]:
				pairs += 1
				if map.regions[other]["biome"] == region["biome"]:
					shared += 1
	assert_true(shared * 2 > pairs, "%d of %d neighbor pairs share a biome" % [shared, pairs])


func test_dials_add_the_biome_modifiers() -> void:
	var planet := _planet(4, 0, 2, 4, 2, "molten_rock")
	var map := RegionMap.generate(5, planet)
	var by_id := {}
	for entry: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		by_id[entry["id"]] = entry
	for region: Dictionary in map.regions:
		var modifiers: Dictionary = by_id[region["biome"]]["modifiers"]
		for dial: String in Planet.LEVEL_DIALS:
			var expected := clampi(planet.get(dial) + int(modifiers.get(dial, 0)), 0, 4)
			assert_eq(region["dials"][dial], expected, "%s %s" % [region["biome"], dial])
		assert_eq(region["dials"]["liquid"], "molten_rock")


func test_start_region_fits_the_tier_one_traits_best() -> void:
	var starts := {}
	var lowest_id_starts := 0
	for world_seed: int in SEED_COUNT:
		var planet := PlanetGenerator.generate(world_seed, true)
		var map := RegionMap.generate(world_seed, planet)
		var fits := _fits(world_seed, planet, map)
		var start := RegionMap.start_region(world_seed, planet, map)
		var best: int = fits.max()
		assert_eq(fits[start], best, "seed %d: %s" % [world_seed, fits])
		var has_inner := false
		for id: int in fits.size():
			has_inner = has_inner or (fits[id] == best and map.is_inner(id))
		if has_inner:
			assert_true(
				map.is_inner(start), "seed %d: start %d is on a border" % [world_seed, start]
			)
		if fits.find(best) == start:
			lowest_id_starts += 1
		starts[start] = true
	# The seed of life fits every region, so it alone would always pick region 0.
	assert_true(starts.size() > 1, "10 seeds all start in region %s" % str(starts.keys()))
	# Ids run row by row from the north pole: the lowest id is always near the top.
	assert_true(lowest_id_starts < SEED_COUNT, "every seed starts at the lowest id")


## Seeds whose best biome lies only near a pole are counted apart: there is nowhere else.
func test_few_starts_lie_near_a_pole() -> void:
	var near_pole := 0
	var only_near_pole := 0
	for world_seed: int in range(1, 21):
		var planet := PlanetGenerator.generate(world_seed, true)
		var map := RegionMap.generate(world_seed, planet)
		var fits := _fits(world_seed, planet, map)
		var best: int = fits.max()
		var elsewhere := false
		for id: int in fits.size():
			elsewhere = elsewhere or (fits[id] == best and not _near_pole(id))
		if not elsewhere:
			only_near_pole += 1
		elif _near_pole(RegionMap.start_region(world_seed, planet, map)):
			near_pole += 1
	assert_true(near_pole < 5, "%d of %d starts near a pole" % [near_pole, 20 - only_near_pole])


## The seed picks the start biome among the tied ones first, so the largest biome does not
## win almost every time.
func test_starts_lie_in_varied_biomes() -> void:
	var biomes := {}
	for world_seed: int in 20:
		var planet := PlanetGenerator.generate(world_seed, true)
		var map := RegionMap.generate(world_seed, planet)
		biomes[map.regions[RegionMap.start_region(world_seed, planet, map)]["biome"]] = true
	assert_true(biomes.size() >= 3, "20 seeds start only in %s" % str(biomes.keys()))


func _near_pole(id: int) -> bool:
	var row := floori(id / float(RegionMap.columns))
	return row < POLE_ROWS or row >= RegionMap.rows - POLE_ROWS


func test_shipped_biomes_load_without_errors() -> void:
	var catalog := BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH)
	assert_eq(catalog.errors, [] as Array[String])
	assert_true(catalog.biomes.size() >= 8 and catalog.biomes.size() <= 10)


func test_unknown_dial_in_requires_is_an_error() -> void:
	var catalog := BiomeCatalog.from_data([_biome({"requires": {"humidity": {"min": 1}}})])
	assert_eq(catalog.errors, ["test_bog: unknown dial humidity"] as Array[String])
	assert_eq(catalog.biomes.size(), 0)
	catalog = BiomeCatalog.from_data([_biome({"requires": {"chemistry": {"any": ["iron"]}}})])
	assert_eq(catalog.errors, ["test_bog: unknown dial chemistry"] as Array[String])


func test_unknown_dial_in_modifiers_is_an_error() -> void:
	var catalog := BiomeCatalog.from_data([_biome({"modifiers": {"humidity": 1}})])
	assert_eq(catalog.errors, ["test_bog: unknown dial humidity in modifiers"] as Array[String])
	catalog = BiomeCatalog.from_data([_biome({"modifiers": {"liquid": 1}})])
	assert_eq(catalog.errors.size(), 1)


func test_bad_biome_fields_are_errors() -> void:
	assert_eq(BiomeCatalog.from_data([_biome({})]).errors, [] as Array[String])
	assert_eq(BiomeCatalog.from_data([_biome({"modifiers": {"light": 0.5}})]).errors.size(), 1)
	assert_eq(BiomeCatalog.from_data([_biome({"name": ""})]).errors.size(), 1)
	assert_eq(BiomeCatalog.from_data([_biome({}), _biome({})]).errors.size(), 1)


func test_a_biome_without_a_line_is_an_error() -> void:
	var expected: Array[String] = ["test_bog: line is empty"]
	var entry := _biome({})
	entry.erase("line")
	assert_eq(BiomeCatalog.from_data([entry]).errors, expected)
	assert_eq(BiomeCatalog.from_data([_biome({"line": " "})]).errors, expected)


func test_every_shipped_biome_has_a_line() -> void:
	var text := FileAccess.get_file_as_string(BiomeCatalog.DEFAULT_PATH)
	var entries: Array = JSON.parse_string(text)
	for entry: Dictionary in entries:
		assert_true(not str(entry.get("line", "")).strip_edges().is_empty(), entry["id"])


func test_a_biome_without_a_trait_that_opens_it_is_an_error() -> void:
	var expected: Array[String] = ["test_bog: opened_by must be a non-empty list of trait ids"]
	var entry := _biome({})
	entry.erase("opened_by")
	assert_eq(BiomeCatalog.from_data([entry]).errors, expected)
	assert_eq(BiomeCatalog.from_data([_biome({"opened_by": []})]).errors, expected)
	assert_eq(BiomeCatalog.from_data([_biome({"opened_by": [3]})]).errors.size(), 1)


func test_a_biome_without_parts_that_fit_it_is_an_error() -> void:
	var expected: Array[String] = ["test_bog: parts must be a non-empty list of part ids"]
	var entry := _biome({})
	entry.erase("parts")
	assert_eq(BiomeCatalog.from_data([entry]).errors, expected)
	assert_eq(BiomeCatalog.from_data([_biome({"parts": []})]).errors, expected)
	assert_eq(BiomeCatalog.from_data([_biome({"parts": [3]})]).errors.size(), 1)


func test_every_shipped_biome_is_opened_by_catalog_traits() -> void:
	var trait_ids := {}
	for entry: Dictionary in TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH).traits:
		trait_ids[entry["id"]] = true
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		for id: String in biome["opened_by"]:
			assert_true(trait_ids.has(id), "%s: unknown trait %s" % [biome["id"], id])


func _biome(overrides: Dictionary) -> Dictionary:
	var entry := {
		"id": "test_bog",
		"name": "Test Bog",
		"line": "Wet ground for tests.",
		"requires": {"light": {"max": 2}},
		"modifiers": {"light": -1},
		"opened_by": ["fin_tail"],
		"parts": ["fins"],
	}
	entry.merge(overrides, true)
	return entry


func _fits(world_seed: int, planet: Planet, map: RefCounted) -> Array[int]:
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	var tree := SkillTree.build(world_seed, planet, map)
	var starting := tree.filter(func(entry: Dictionary) -> bool: return int(entry["tier"]) == 1)
	var fits: Array[int] = []
	for region: Dictionary in map.regions:
		var dials: Dictionary = region["dials"].duplicate()
		dials["chemistry"] = chemistry_id
		var fit := 0
		for entry: Dictionary in starting:
			if Conditions.meets(dials, entry["requires"]):
				fit += 1
		fits.append(fit)
	return fits


func _biomes(map: RefCounted) -> Array:
	var seen := {}
	for region: Dictionary in map.regions:
		seen[region["biome"]] = true
	return seen.keys()


func _planet(
	temperature: int, light: int, gravity: int, radiation: int, atmosphere: int, liquid: String
) -> Planet:
	var planet := Planet.new()
	planet.temperature = temperature
	planet.light = light
	planet.gravity = gravity
	planet.radiation = radiation
	planet.atmosphere = atmosphere
	planet.liquid = liquid
	planet.geology = ["iron", "crystal"]
	return planet
