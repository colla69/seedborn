extends "res://tests/test_case.gd"

const RivalGenerator := preload("res://src/world/rival_generator.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")

const LAST_SEED := 200


func test_every_seed_has_a_rival_away_from_the_first_region() -> void:
	for seed_value: int in range(1, LAST_SEED + 1):
		var world := _world(seed_value)
		var rivals: Array[Dictionary] = _rivals(seed_value, world)
		var label := "seed %d" % seed_value
		assert_true(
			(
				rivals.size() >= RivalGenerator.MIN_RIVALS
				and rivals.size() <= RivalGenerator.MAX_RIVALS
			),
			"%s: %d rivals" % [label, rivals.size()]
		)
		var start: int = world["start"]
		var near: Array = world["map"].regions[start]["neighbors"]
		for rival: Dictionary in rivals:
			var home: int = rival["home"]
			assert_true(home != start and not near.has(home), "%s: home %d" % [label, home])
			assert_eq(rival["populations"], {home: RivalGenerator.START_POPULATION}, label)


func test_rivals_have_names_and_traits_from_the_tree() -> void:
	for seed_value: int in range(1, 21):
		var world := _world(seed_value)
		var ids: Array = world["tree"].map(func(entry: Dictionary) -> String: return entry["id"])
		var names := {}
		for rival: Dictionary in _rivals(seed_value, world):
			assert_true(not rival["name"].is_empty())
			names[rival["name"]] = true
			assert_eq(rival["traits"][0], "seed_of_life")
			assert_true(rival["traits"].size() >= 2, str(rival["traits"]))
			for id: String in rival["traits"]:
				assert_true(ids.has(id), "seed %d: %s is in the tree" % [seed_value, id])
		assert_eq(names.size(), _rivals(seed_value, world).size(), "names differ")


func test_same_seed_gives_same_rivals() -> void:
	for seed_value: int in [3, 42, 177]:
		var world := _world(seed_value)
		assert_eq(_rivals(seed_value, world), _rivals(seed_value, _world(seed_value)))


func _rivals(seed_value: int, world: Dictionary) -> Array[Dictionary]:
	return RivalGenerator.generate(
		seed_value, world["tree"], world["map"], world["start"], world["opened_by"]
	)


func _world(seed_value: int) -> Dictionary:
	var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
	var map := RegionMap.generate(seed_value, planet)
	var chemistry: Dictionary = ChemistryPicker.chemistry(seed_value, planet)
	var opened_by := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		opened_by[biome["id"]] = biome["opened_by"]
	return {
		"tree": SkillTree.build(planet, chemistry["id"], map),
		"map": map,
		"start": RegionMap.start_region(seed_value, planet, map),
		"opened_by": opened_by,
	}
