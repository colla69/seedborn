extends "res://tests/test_case.gd"

const SpeciesName := preload("res://src/world/species_name.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const GameState := preload("res://src/game/game_state.gd")

## Each seed makes a 2,560-hex map, so the seeds are few.
const SEEDS := 20
## The rivals' names before the species had a name: naming it must not change them.
const PINNED_RIVAL_NAMES := {
	1: ["Ossatal", "Nygrim", "Threnkari"],
	2: ["Velvex", "Ilumora", "Ossaess"],
	3: ["Maukari"],
}


func test_the_same_seed_gives_the_same_name() -> void:
	var rivals: Array[String] = ["Quovex"]
	assert_eq(SpeciesName.of(7, rivals), SpeciesName.of(7, rivals))
	assert_true(not SpeciesName.of(7, rivals).is_empty())


func test_a_rival_name_makes_it_draw_again() -> void:
	var none: Array[String] = []
	var first := SpeciesName.of(7, none)
	var taken: Array[String] = [first]
	var second := SpeciesName.of(7, taken)
	assert_true(second != first, "drew again: %s" % second)


func test_the_name_differs_from_every_rival_name() -> void:
	for seed_value: int in range(1, SEEDS + 1):
		var names := _rival_names(seed_value)
		var species := SpeciesName.of(seed_value, names)
		assert_true(not names.has(species), "seed %d: %s in %s" % [seed_value, species, names])


func test_the_rivals_keep_their_names() -> void:
	for seed_value: int in PINNED_RIVAL_NAMES:
		assert_eq(_rival_names(seed_value) as Array, PINNED_RIVAL_NAMES[seed_value])


func test_a_new_game_names_the_species() -> void:
	var game := GameState.new_game(42, true)
	var names: Array[String] = []
	for rival: Dictionary in game.rivals:
		names.append(rival["name"])
	assert_eq(game.species_name, SpeciesName.of(42, names))


func _rival_names(seed_value: int) -> Array[String]:
	var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
	var map := RegionMap.generate(seed_value, planet)
	var opened_by := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		opened_by[biome["id"]] = biome["opened_by"]
	var rivals := RivalGenerator.generate(
		seed_value,
		SkillTree.build(seed_value, planet, map),
		map,
		RegionMap.start_region(seed_value, planet, map),
		opened_by
	)
	var names: Array[String] = []
	for rival: Dictionary in rivals:
		names.append(rival["name"])
	return names
