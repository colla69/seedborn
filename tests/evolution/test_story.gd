extends "res://tests/test_case.gd"

const Story := preload("res://src/evolution/story.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")

const SEED_COUNT := 200


func test_same_seed_gives_same_story() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			assert_eq(
				Story.tell(world_seed, mild),
				Story.tell(world_seed, mild),
				"seed %d mild %s" % [world_seed, mild]
			)


func test_every_trait_line_gives_its_cause() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var lines := Story.tell(world_seed, mild)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_eq(lines.size(), 5, label)
			assert_true(lines[0].begins_with("Planet: "), "%s: %s" % [label, lines[0]])
			for line in lines.slice(2):
				assert_true(
					line.contains("because") or line.contains("possible anywhere"),
					"%s: %s" % [label, line]
				)


func test_planet_line_names_every_dial() -> void:
	var line := Story.tell(7, false)[0]
	for dial: String in ["temperature", "light", "gravity", "radiation", "atmosphere"]:
		assert_true(line.contains("(%s " % dial), line)
	assert_true(line.contains("seas"), line)
	for material: String in PlanetGenerator.generate(7, false).geology:
		assert_true(line.contains(material), line)


func test_chemistry_line_names_the_chemistry_and_its_cause() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var chemistry := ChemistryPicker.chemistry(world_seed, planet)
			var line := Story.tell(world_seed, mild)[1]
			assert_true(
				line.begins_with("%s life — because " % chemistry["name"]),
				"seed %d mild %s: %s" % [world_seed, mild, line]
			)


func test_chemistry_line_names_the_material_it_needs() -> void:
	# Seed 5 mild gives iron life on a planet rich in iron, silicon and carbon.
	var planet := PlanetGenerator.generate(5, true)
	assert_eq(planet.geology.size(), 3)
	assert_eq(ChemistryPicker.chemistry(5, planet)["id"], "iron")
	assert_eq(Story.tell(5, true)[1], "Iron life — because the planet is rich in iron.")


func test_trait_that_needs_a_chemistry_names_it() -> void:
	var found := false
	for world_seed: int in SEED_COUNT:
		for line: String in Story.tell(world_seed, false).slice(2):
			if line.contains("life is "):
				found = true
	assert_true(found, "no trait line names its chemistry in %d seeds" % SEED_COUNT)
