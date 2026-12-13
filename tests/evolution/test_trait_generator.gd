extends "res://tests/test_case.gd"

const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")

const RegionMap := preload("res://src/world/region_map.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")

## Six branches of three and the four forks of TraitGenerator.FORKS.
const COUNT := 22
## Each seed makes a 2,560-hex map, so the seeds are few.
const SEEDS := 10
## Words a sentence may repeat without reading badly.
const JOINING_WORDS: Array[String] = [
	"a", "an", "the", "and", "or", "of", "to", "into", "in", "on", "at", "it", "its", "with"
]


func test_the_same_seed_and_planet_give_the_same_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	assert_eq(_generate(7, planet), _generate(7, planet))


func test_another_seed_gives_other_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	var first := _generate(7, planet)
	var other := _generate(8, planet)
	assert_true(first != other, "seeds 7 and 8 gave the same traits")


func test_generated_traits_pass_the_trait_catalog_checks() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var entries: Array = [_root()]
		entries.append_array(_generate(seed_value, planet))
		var catalog := TraitCatalog.from_data(entries)
		assert_eq(catalog.errors, [], "seed %d" % seed_value)
		assert_eq(catalog.traits.size(), 1 + COUNT, "seed %d" % seed_value)


func test_every_trait_has_an_effect_the_rules_read() -> void:
	var biome_ids: Array = BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes.map(
		func(biome: Dictionary) -> String: return biome["id"]
	)
	var predator_ids := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH).map(
		func(kind: Dictionary) -> String: return kind["id"]
	)
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in _generate(seed_value, planet):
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
		var traits := _generate(seed_value, planet)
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
	var ice := _generate(1, _ice_planet())
	var lava := _generate(1, _lava_planet())
	var ice_materials := _tier_one_materials(ice)
	var lava_materials := _tier_one_materials(lava)
	assert_true(ice_materials.has("frost"), str(ice_materials))
	assert_true(lava_materials.has("basalt"), str(lava_materials))
	for material: String in ice_materials:
		assert_true(not lava_materials.has(material), "both planets grow %s" % material)


func test_a_third_tier_needs_the_land_its_parent_opened() -> void:
	var traits := _generate(1, _lava_planet())
	var by_id := _by_id(traits)
	var checked := 0
	for top: Dictionary in traits:
		var parent: Dictionary = by_id.get(top["after"][0], {})
		if int(top["tier"]) == TraitGenerator.TOP_TIER and not parent["opens"].is_empty():
			assert_eq(top["needs_region"], parent["opens"], top["id"])
			checked += 1
	assert_true(checked > 0, "no branch opened a land")


func test_each_given_biome_has_a_tier_one_opener_and_no_other_biome_opens() -> void:
	var biomes := ["plains", "deep_caves", "ice_sheet"]
	for seed_value: int in SEEDS:
		var traits := TraitGenerator.generate(seed_value, _ice_planet(), "carbon", biomes, COUNT)
		for biome: String in biomes:
			var openers := traits.filter(
				func(entry: Dictionary) -> bool:
					return int(entry["tier"]) == 1 and entry["opens"].has(biome)
			)
			assert_true(not openers.is_empty(), "seed %d: nothing opens %s" % [seed_value, biome])
		for entry: Dictionary in traits:
			for biome: String in entry["opens"]:
				assert_true(biomes.has(biome), "%s opens %s, not on the map" % [entry["id"], biome])


## Openers took the first body part left, so the books read "Sun Fins" for the Plains.
func test_every_trait_that_opens_a_land_has_a_part_the_land_lists() -> void:
	var listed := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		listed[biome["id"]] = biome["parts"]
	for seed_value: int in SEEDS * 4:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in _generate(seed_value, planet):
			for biome: String in entry["opens"]:
				var label := "seed %d: %s opens %s" % [seed_value, entry["id"], biome]
				assert_true(listed[biome].has(entry["part"]), label)


func test_each_biome_lists_known_parts_and_one_that_grows_on_any_planet() -> void:
	var parts := _parts_by_id()
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		var unconditional := 0
		for id: String in biome["parts"]:
			assert_true(parts.has(id), "%s lists unknown part %s" % [biome["id"], id])
			if parts.has(id) and not parts[id].has("when"):
				unconditional += 1
		assert_true(unconditional > 0, "%s has no part for every planet" % biome["id"])


## A branch whose last two effects were both +1 EP forked into two tier 3 traits that
## differed only in name: an "or" pair with nothing to choose. Such twins fork last.
func test_forks_go_first_to_branches_whose_two_choices_differ() -> void:
	var twins: Array = [{"opens": "plains"}, {"ep": 1}, {"ep": 1}, {"ep": 1}]
	var differ: Array = [{"opens": "plains"}, {"ep": 1}, {"ep": 1}, {"protects": "snapper"}]
	var all_steps: Array = [twins, differ, twins, differ]
	assert_eq(TraitGenerator._fork_picks(all_steps, 2), [1, 3] as Array[int])
	assert_eq(TraitGenerator._fork_picks(all_steps, 3), [1, 3, 0] as Array[int])


func test_a_fork_is_two_tier_three_traits_of_one_parent_that_exclude_each_other() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var traits := _generate(seed_value, planet)
		var by_id := _by_id(traits)
		var forks := 0
		for entry: Dictionary in traits:
			for other_id: String in entry.get("excludes", []):
				var other: Dictionary = by_id[other_id]
				var label := "seed %d, %s or %s" % [seed_value, entry["id"], other_id]
				assert_eq(int(entry["tier"]), TraitGenerator.TOP_TIER, label)
				assert_eq(entry["after"], other["after"], label)
				assert_true(entry["name"] != other["name"], label + ": one name")
				forks += 1
		assert_eq(forks, 2 * TraitGenerator.FORKS, "seed %d" % seed_value)


func test_a_part_grows_only_where_the_planet_meets_its_needs() -> void:
	var parts := _parts_by_id()
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var dials := planet.to_dict()
		for entry: Dictionary in _generate(seed_value, planet):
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
		for entry: Dictionary in _generate(seed_value, planet):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			assert_true(not ["eyes", "lungs"].has(entry["part"]), label)


## Gliders on a gravity 4 planet read as a break: the handwritten Glider Flaps also
## needs gravity 2 or less.
func test_flaps_never_grow_where_gravity_is_above_two() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for chemistry: Dictionary in ChemistryPicker.all_chemistries():
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				if entry["part"] == "flaps":
					var label := (
						"seed %d, %s at gravity %d" % [seed_value, entry["name"], planet.gravity]
					)
					assert_true(planet.gravity <= 2, label)


func test_tier_one_descriptions_put_no_article_before_a_plural() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in _generate(seed_value, planet):
			assert_true(not str(entry["description"]).begins_with("A first"), entry["description"])


## "Frost Frost Fins" or "carry life into the caves and carry life into the plains" reads
## as a bug. Small joining words may repeat.
func test_no_name_or_description_repeats_a_word() -> void:
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		for seed_value: int in SEEDS:
			var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				for text: String in [entry["name"], entry["description"]]:
					var repeated := _repeated_word(text)
					assert_eq(repeated, "", "seed %d, %s: %s" % [seed_value, entry["id"], text])


func test_every_pattern_fills_without_a_missing_word() -> void:
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		for seed_value: int in SEEDS:
			var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				for text: String in [entry["name"], entry["description"]]:
					var label := "seed %d, %s: %s" % [seed_value, entry["id"], text]
					assert_true(not text.contains("{") and not text.contains("}"), label)
					assert_true(not text.contains("  ") and text == text.strip_edges(), label)
					assert_true(not text.contains(" ,") and not text.contains(" ."), label)
				assert_true(str(entry["description"]).ends_with("."), entry["description"])
				assert_eq(str(entry["description"]).count(". "), 0, entry["description"])


func test_each_chemistry_grows_its_own_traits_and_never_those_of_another() -> void:
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		var own := 0
		for seed_value: int in SEEDS:
			var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				var needs: Dictionary = entry["requires"].get(Conditions.CHEMISTRY_DIAL, {})
				if not needs.is_empty():
					assert_eq(
						needs["any"], [chemistry["id"]], "seed %d, %s" % [seed_value, entry["id"]]
					)
					own += 1
		assert_true(own > 0, "%s never grew a trait of its own" % chemistry["id"])


func test_a_chemistry_material_also_needs_a_planet_dial_or_a_liquid() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH)
	)
	var chemistries := {}
	for material: Dictionary in words["materials"]:
		if TraitGenerator.is_of_chemistry(material):
			assert_true(material["when"].size() > 1, "%s needs only a chemistry" % material["id"])
			chemistries[material["when"][Conditions.CHEMISTRY_DIAL]["any"][0]] = true
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		assert_true(chemistries.has(chemistry["id"]), "%s has no material" % chemistry["id"])


static func _generate(seed_value: int, planet: Planet) -> Array[Dictionary]:
	var chemistry_id: String = ChemistryPicker.chemistry(seed_value, planet)["id"]
	return _generate_for(seed_value, planet, chemistry_id)


static func _generate_for(
	seed_value: int, planet: Planet, chemistry_id: String
) -> Array[Dictionary]:
	var biomes := SkillTree.biomes_on(RegionMap.generate(seed_value, planet))
	return TraitGenerator.generate(seed_value, planet, chemistry_id, biomes, COUNT)


static func _by_id(traits: Array[Dictionary]) -> Dictionary:
	var found := {}
	for entry: Dictionary in traits:
		found[entry["id"]] = entry
	return found


static func _parts_by_id() -> Dictionary:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH)
	)
	var found := {}
	for kind: String in words["parts"]:
		for part: Dictionary in words["parts"][kind]:
			found[part["id"]] = part
	return found


## The first word of text, ignoring case and punctuation, that comes twice, or "".
static func _repeated_word(text: String) -> String:
	var seen := {}
	for raw: String in text.to_lower().split(" ", false):
		var word := raw.strip_edges().trim_suffix(",").trim_suffix(".")
		if JOINING_WORDS.has(word):
			continue
		if seen.has(word):
			return word
		seen[word] = true
	return ""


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
