extends "res://tests/test_case.gd"

const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

const BRANCHES := 6
const SEEDS := 50


func test_the_same_seed_and_planet_give_the_same_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	assert_eq(
		TraitGenerator.generate(7, planet, BRANCHES), TraitGenerator.generate(7, planet, BRANCHES)
	)


func test_another_seed_gives_other_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	var first := TraitGenerator.generate(7, planet, BRANCHES)
	var other := TraitGenerator.generate(8, planet, BRANCHES)
	assert_true(first != other, "seeds 7 and 8 gave the same traits")


func test_generated_traits_pass_the_trait_catalog_checks() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var entries: Array = [_root()]
		entries.append_array(TraitGenerator.generate(seed_value, planet, BRANCHES))
		var catalog := TraitCatalog.from_data(entries)
		assert_eq(catalog.errors, [], "seed %d" % seed_value)
		assert_eq(
			catalog.traits.size(), 1 + BRANCHES * TraitGenerator.TOP_TIER, "seed %d" % seed_value
		)


func test_every_trait_has_an_effect_the_rules_read() -> void:
	var biome_ids: Array = BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes.map(
		func(biome: Dictionary) -> String: return biome["id"]
	)
	var predator_ids := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH).map(
		func(kind: Dictionary) -> String: return kind["id"]
	)
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in TraitGenerator.generate(seed_value, planet, BRANCHES):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			assert_true(_power(entry) > 0, "%s has no effect" % label)
			for biome: String in entry["opens"]:
				assert_true(biome_ids.has(biome), "%s opens unknown %s" % [label, biome])
			for predator: String in entry["protects"]:
				assert_true(
					predator_ids.has(predator), "%s protects from unknown %s" % [label, predator]
				)
			assert_true(not entry["requires"].is_empty(), "%s does not raise fit" % label)


func test_a_child_keeps_its_parents_material_and_has_a_stronger_effect() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var traits := TraitGenerator.generate(seed_value, planet, BRANCHES)
		var by_id := {}
		for entry: Dictionary in traits:
			by_id[entry["id"]] = entry
		for child: Dictionary in traits:
			if int(child["tier"]) == 1:
				continue
			var parent: Dictionary = by_id[child["after"][0]]
			var label := "seed %d, %s after %s" % [seed_value, child["id"], parent["id"]]
			assert_eq(child["material"], parent["material"], label)
			assert_eq(child["requires"], parent["requires"], label)
			assert_true(_power(child) > _power(parent), label + ": not stronger")
			assert_true(int(child["ep"]) >= int(parent["ep"]), label + ": less EP")
			for biome: String in parent["opens"]:
				assert_true(child["opens"].has(biome), label + ": lost " + biome)
			for predator: String in parent["protects"]:
				assert_true(child["protects"].has(predator), label + ": lost " + predator)


func test_tier_one_follows_the_planet() -> void:
	var ice := TraitGenerator.generate(1, _ice_planet(), BRANCHES)
	var lava := TraitGenerator.generate(1, _lava_planet(), BRANCHES)
	var ice_materials := _tier_one_materials(ice)
	var lava_materials := _tier_one_materials(lava)
	assert_true(ice_materials.has("frost"), str(ice_materials))
	assert_true(lava_materials.has("basalt"), str(lava_materials))
	for material: String in ice_materials:
		assert_true(not lava_materials.has(material), "both planets grow %s" % material)


func test_a_third_tier_needs_the_land_its_branch_opened() -> void:
	var traits := TraitGenerator.generate(1, _lava_planet(), BRANCHES)
	var checked := 0
	for index: int in range(0, traits.size(), TraitGenerator.TOP_TIER):
		var first: Dictionary = traits[index]
		var top: Dictionary = traits[index + TraitGenerator.TOP_TIER - 1]
		if not first["opens"].is_empty():
			assert_eq(top["needs_region"], first["opens"], top["id"])
			checked += 1
	assert_true(checked > 0, "no branch opened a land")


func test_a_part_grows_only_where_the_planet_meets_its_needs() -> void:
	var parts := _parts_by_id()
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var dials := planet.to_dict()
		for entry: Dictionary in TraitGenerator.generate(seed_value, planet, BRANCHES):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			var needs: Dictionary = parts[entry["part"]].get("when", {})
			assert_true(Conditions.meets(dials, needs), label + ": planet fails the part")
			for dial: String in needs:
				for bound: String in needs[dial]:
					assert_true(
						entry["requires"].get(dial, {}).has(bound),
						label + ": requires lacks " + dial
					)


func test_a_dark_airless_planet_grows_no_eyes_and_no_lungs() -> void:
	var planet := _ice_planet()
	planet.light = 0
	planet.atmosphere = 0
	for seed_value: int in SEEDS:
		for entry: Dictionary in TraitGenerator.generate(seed_value, planet, BRANCHES):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			assert_true(not ["eyes", "lungs"].has(entry["part"]), label)


func test_tier_one_descriptions_put_no_article_before_a_plural() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in TraitGenerator.generate(seed_value, planet, BRANCHES):
			assert_true(not str(entry["description"]).begins_with("A first"), entry["description"])


static func _parts_by_id() -> Dictionary:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH)
	)
	var found := {}
	for kind: String in words["parts"]:
		for part: Dictionary in words["parts"][kind]:
			found[part["id"]] = part
	return found


static func _power(entry: Dictionary) -> int:
	return entry["opens"].size() + entry["protects"].size() + int(entry["ep"])


static func _tier_one_materials(traits: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in traits:
		if int(entry["tier"]) == 1 and not found.has(entry["material"]):
			found.append(entry["material"])
	return found


static func _root() -> Dictionary:
	return {
		"id": TraitGenerator.ROOT_ID,
		"name": "Seed of Life",
		"description": "A small speck of life.",
		"kind": "origin",
		"tier": 0,
		"after": [],
		"requires": {},
	}


static func _ice_planet() -> Planet:
	var planet := Planet.new()
	planet.temperature = 0
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 0
	planet.atmosphere = 2
	planet.liquid = "water"
	planet.geology = ["carbon", "iron"]
	return planet


static func _lava_planet() -> Planet:
	var planet := Planet.new()
	planet.temperature = 4
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 3
	planet.atmosphere = 1
	planet.liquid = "molten_rock"
	planet.geology = ["sulfur", "crystal"]
	return planet
