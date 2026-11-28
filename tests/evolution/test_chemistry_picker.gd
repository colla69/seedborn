extends "res://tests/test_case.gd"

const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")

const SEED_COUNT := 1000
const MIN_APPEARANCES := 50
## Mild planets have no lava and always a sea, so silicon life finds only the few frozen
## methane worlds there.
const MIN_MILD_SILICON_APPEARANCES := 15
## The fallback must cover under 5 % of the seeds.
const MAX_FALLBACKS := 50
const IDS: Array[String] = ["carbon", "iron", "copper", "crystal", "silicon", "sulfur"]


func test_the_file_has_the_six_chemistries() -> void:
	var ids: Array[String] = []
	for entry: Dictionary in ChemistryPicker.all_chemistries():
		ids.append(entry["id"])
		for field: String in ["name", "description"]:
			assert_true(not str(entry.get(field, "")).is_empty(), "%s: %s" % [entry["id"], field])
	assert_eq(ids, IDS)


func test_same_seed_gives_same_chemistry() -> void:
	for world_seed: int in 50:
		var planet := PlanetGenerator.generate(world_seed, false)
		assert_eq(
			ChemistryPicker.chemistry(world_seed, planet)["id"],
			ChemistryPicker.chemistry(world_seed, planet)["id"],
			"seed %d" % world_seed
		)


func test_chosen_chemistry_is_possible() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var possible := ChemistryPicker.possible_chemistries(planet)
			if possible.is_empty():
				continue
			assert_true(
				possible.has(ChemistryPicker.chemistry(world_seed, planet)),
				"seed %d mild %s" % [world_seed, mild]
			)


func test_each_chemistry_appears_often() -> void:
	for mild: bool in [true, false]:
		var counts := {}
		for world_seed: int in SEED_COUNT:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
			counts[id] = counts.get(id, 0) + 1
		for id: String in IDS:
			var minimum := (
				MIN_MILD_SILICON_APPEARANCES if mild and id == "silicon" else MIN_APPEARANCES
			)
			assert_true(counts.get(id, 0) >= minimum, "mild %s: %s in %s" % [mild, id, counts])


func test_fallback_is_rare() -> void:
	for mild: bool in [true, false]:
		var fallbacks := 0
		for world_seed: int in SEED_COUNT:
			var planet := PlanetGenerator.generate(world_seed, mild)
			if ChemistryPicker.possible_chemistries(planet).is_empty():
				fallbacks += 1
		assert_true(fallbacks < MAX_FALLBACKS, "mild %s: %d fallbacks" % [mild, fallbacks])


func test_no_fitting_chemistry_falls_back_to_carbon() -> void:
	var planet := Planet.new()
	planet.temperature = 0
	planet.light = 4
	planet.gravity = 0
	planet.liquid = "water"
	planet.geology = ["crystal", "silicon", "sulfur"]
	assert_true(ChemistryPicker.possible_chemistries(planet).is_empty())
	assert_eq(ChemistryPicker.chemistry(1, planet)["id"], "carbon")


func test_chemistry_depends_on_the_seed() -> void:
	var planet := Planet.new()
	planet.temperature = 4
	planet.light = 0
	planet.gravity = 4
	planet.liquid = "water"
	planet.geology = ["carbon", "iron", "copper"]
	var seen := {}
	for world_seed: int in 20:
		seen[ChemistryPicker.chemistry(world_seed, planet)["id"]] = true
	assert_true(seen.size() > 1, "20 seeds gave one chemistry")
