extends "res://tests/test_case.gd"

const PlanetDescription := preload("res://src/world/planet_description.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")

const SEED_COUNT := 100
## A sentence ends with one of these, followed by a space or the end of the text.
const SENTENCE_END := "[.!?](\\s|$)"


func test_same_seed_gives_same_ambient_and_rows() -> void:
	for world_seed: int in [1, 42, 9001]:
		var planet := PlanetGenerator.generate(world_seed, false)
		var map := RegionMap.generate(world_seed, planet)
		assert_eq(
			PlanetDescription.ambient(world_seed, planet),
			PlanetDescription.ambient(world_seed, planet)
		)
		assert_eq(
			PlanetDescription.biome_rows(world_seed, map),
			PlanetDescription.biome_rows(world_seed, map)
		)


func test_ambients_differ_between_seeds() -> void:
	var seen := {}
	for world_seed: int in 20:
		seen[PlanetDescription.ambient(world_seed, PlanetGenerator.generate(world_seed, true))] = true
	assert_true(seen.size() > 10, "20 seeds gave only %d ambients" % seen.size())


func test_the_ambient_is_two_or_three_sentences_with_every_placeholder_filled() -> void:
	var ends := RegEx.create_from_string(SENTENCE_END)
	for world_seed: int in SEED_COUNT:
		var planet := PlanetGenerator.generate(world_seed, world_seed % 2 == 0)
		var text := PlanetDescription.ambient(world_seed, planet)
		var sentences := ends.search_all(text).size()
		assert_true(
			sentences in [2, 3], "seed %d: %d sentences in %s" % [world_seed, sentences, text]
		)
		assert_true(
			not ("{" in text or "}" in text),
			"seed %d: a placeholder left in %s" % [world_seed, text]
		)


func test_a_planet_with_a_dial_at_an_end_gets_a_third_sentence() -> void:
	var ends := RegEx.create_from_string(SENTENCE_END)
	var planet := PlanetGenerator.generate(3, false)
	for dial: String in Planet.LEVEL_DIALS:
		planet.set(dial, 2)
	assert_eq(ends.search_all(PlanetDescription.ambient(3, planet)).size(), 2)
	planet.radiation = Planet.LEVEL_MAX
	assert_eq(ends.search_all(PlanetDescription.ambient(3, planet)).size(), 3)


func test_shares_add_up_to_100_largest_first() -> void:
	for world_seed: int in SEED_COUNT:
		var planet := PlanetGenerator.generate(world_seed, world_seed % 2 == 0)
		var rows := PlanetDescription.biome_rows(world_seed, RegionMap.generate(world_seed, planet))
		var total := 0
		var previous := 100
		for row: Dictionary in rows:
			total += int(row["share"])
			assert_true(
				int(row["share"]) <= previous, "seed %d: rows not largest first" % world_seed
			)
			previous = row["share"]
		assert_eq(total, 100, "seed %d" % world_seed)


func test_a_row_counts_the_regions_of_its_biome() -> void:
	var planet := PlanetGenerator.generate(7, false)
	var map := RegionMap.generate(7, planet)
	var counts := {}
	for region: Dictionary in map.regions:
		counts[region["biome"]] = int(counts.get(region["biome"], 0)) + 1
	var rows := PlanetDescription.biome_rows(7, map)
	assert_eq(rows.size(), counts.size())
	for row: Dictionary in rows:
		var exact: float = float(counts[row["id"]]) * 100.0 / map.regions.size()
		assert_true(absf(int(row["share"]) - exact) < 1.0, "%s: %s" % [row["id"], row])
		assert_true(not String(row["line"]).is_empty(), row["id"])


func test_every_biome_has_at_least_three_lines() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(PlanetDescription.WORDS_PATH)
	)
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		var lines: Array = words["biomes"].get(biome["id"], [])
		assert_true(lines.size() >= 3, "%s has %d lines" % [biome["id"], lines.size()])


func test_every_ambient_line_is_one_sentence_and_every_case_has_lines() -> void:
	var ambient: Dictionary = (
		JSON.parse_string(FileAccess.get_file_as_string(PlanetDescription.WORDS_PATH))["ambient"]
	)
	var groups: Array = [ambient["opening"]]
	for liquid: String in Planet.LIQUIDS:
		groups.append(ambient["liquid"].get(liquid, []))
	for dial: String in Planet.LEVEL_DIALS:
		for level: int in PlanetDescription.STRIKING_LEVELS:
			groups.append(ambient["striking"].get("%s:%d" % [dial, level], []))
	var ends := RegEx.create_from_string(SENTENCE_END)
	for group: Array in groups:
		assert_true(group.size() >= 3, "a case has %d lines: %s" % [group.size(), group])
		for line: String in group:
			assert_eq(ends.search_all(line).size(), 1, line)
