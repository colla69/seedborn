extends "res://tests/test_case.gd"

const Story := preload("res://src/evolution/story.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## Each seed makes a 2,560-hex map, so the seeds are few.
const SEED_COUNT := 15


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
			assert_eq(lines.size(), 3, label)
			assert_true(lines[2].begins_with("Seed of Life "), "%s: %s" % [label, lines[2]])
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


func test_same_seed_gives_same_tree() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			assert_eq(
				Story.tell_tree(world_seed, mild),
				Story.tell_tree(world_seed, mild),
				"seed %d mild %s" % [world_seed, mild]
			)


func test_every_tree_line_gives_its_cause_and_parents() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var label := "seed %d mild %s" % [world_seed, mild]
			for line: String in Story.tell_tree(world_seed, mild):
				assert_true(line.contains(" — because "), "%s: %s" % [label, line])
				if not line.begins_with("T0 "):
					assert_true(line.contains(" — after "), "%s: %s" % [label, line])


func test_tree_says_why_where_a_trait_comes_from_the_chemistry() -> void:
	# Seed 5 mild gives iron life, so its tree grows lodestone traits.
	var lines := Story.tell_tree(5, true)
	# Only the line of a lodestone trait: other lines name lodestone traits they close.
	var told := Array(lines).filter(
		func(line: String) -> bool: return line.get_slice(" (", 0).contains("Lodestone")
	)
	assert_true(not told.is_empty(), "no lodestone trait in the tree")
	for line: String in told:
		assert_true(line.contains("because life is iron and gravity is "), line)


func test_tree_has_one_line_per_trait_by_tier_then_id() -> void:
	var planet := PlanetGenerator.generate(5, true)
	var keys: Array[String] = []
	var heads := {}
	for entry: Dictionary in SkillTree.build(5, planet, RegionMap.generate(5, planet)):
		var key := "%d %s" % [int(entry["tier"]), entry["id"]]
		keys.append(key)
		heads[key] = "T%d %s (" % [int(entry["tier"]), entry["name"]]
	keys.sort()
	var lines := Story.tell_tree(5, true)
	assert_eq(lines.size(), keys.size())
	for index: int in keys.size():
		assert_true(lines[index].begins_with(heads[keys[index]]), lines[index])


func test_trait_that_excludes_one_in_the_tree_closes_it() -> void:
	var found := false
	for world_seed: int in SEED_COUNT:
		var planet := PlanetGenerator.generate(world_seed, false)
		var tree := SkillTree.build(world_seed, planet, RegionMap.generate(world_seed, planet))
		var ids := tree.map(func(entry: Dictionary) -> String: return entry["id"])
		var lines := Array(Story.tell_tree(world_seed, false))
		for entry: Dictionary in tree:
			var closed: Array = entry.get("excludes", []).filter(
				func(id: String) -> bool: return ids.has(id)
			)
			if closed.is_empty():
				continue
			found = true
			var head := "T%d %s (" % [int(entry["tier"]), entry["name"]]
			var line: String = lines.filter(func(item: String) -> bool: return item.begins_with(head))[0]
			assert_true(line.contains(" — closes "), "seed %d: %s" % [world_seed, line])
	assert_true(found, "no tree has a trait that closes another in %d seeds" % SEED_COUNT)


func test_trait_that_needs_a_region_names_it() -> void:
	var found := false
	for world_seed: int in SEED_COUNT:
		for line: String in Story.tell_tree(world_seed, false):
			if line.contains(" — needs "):
				found = true
	assert_true(found, "no tree line names a region in %d seeds" % SEED_COUNT)
