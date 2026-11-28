extends "res://tests/test_case.gd"

const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

const SEED_COUNT := 1000


func test_every_planet_allows_life() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var possible := TraitPicker.possible_traits(PlanetGenerator.generate(world_seed, mild))
			assert_true(
				possible.size() >= 3,
				"seed %d mild %s: %d traits" % [world_seed, mild, possible.size()]
			)
			assert_true(_senses(possible) >= 1, "seed %d mild %s: no sense" % [world_seed, mild])


func test_starting_traits_are_three_possible_ones_with_a_sense() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var possible := TraitPicker.possible_traits(planet)
			var starting := TraitPicker.starting_traits(world_seed, planet)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_eq(starting.size(), 3, label)
			assert_true(_senses(starting) >= 1, label)
			assert_eq(_ids(starting).size(), 3, "%s: a trait was drawn twice" % label)
			for entry: Dictionary in starting:
				assert_true(possible.has(entry), "%s: %s is not possible" % [label, entry["id"]])


func test_same_seed_gives_same_starting_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	assert_eq(
		_ids(TraitPicker.starting_traits(7, planet)), _ids(TraitPicker.starting_traits(7, planet))
	)


func test_starting_traits_depend_on_the_seed() -> void:
	var planet := _planet(2, 2, 2, 2, 2, "water")
	var seen := {}
	for world_seed in 20:
		seen[str(_ids(TraitPicker.starting_traits(world_seed, planet)))] = true
	assert_true(seen.size() > 1, "20 seeds gave one set of starting traits")


func test_possible_traits_follow_requires() -> void:
	var ids := _ids(TraitPicker.possible_traits(_planet(0, 0, 0, 0, 0, "ammonia")))
	assert_eq(
		ids,
		[
			"tremor_whiskers",
			"heat_pits",
			"drift_fronds",
			"stilt_legs",
			"fin_tail",
			"fluff_coat",
			"slow_burner",
			"rock_licker"
		]
	)


func test_opposite_planets_share_fewer_than_half_their_traits() -> void:
	var dark_cold := _ids(TraitPicker.possible_traits(_planet(0, 0, 2, 0, 2, "ammonia")))
	var bright_hot := _ids(TraitPicker.possible_traits(_planet(4, 4, 2, 4, 2, "none")))
	var shared := dark_cold.filter(func(id: String) -> bool: return bright_hot.has(id))
	var smaller := mini(dark_cold.size(), bright_hot.size())
	assert_true(
		shared.size() * 2 < smaller, "shared %s of %s and %s" % [shared, dark_cold, bright_hot]
	)


func test_geology_condition_needs_one_of_its_materials() -> void:
	var planet := _planet(2, 2, 2, 2, 2, "water")
	var requires := {"geology": {"any": ["iron", "copper"]}}
	planet.geology = ["carbon", "copper"]
	assert_true(Conditions.meets(planet.to_dict(), requires))
	planet.geology = ["carbon", "sulfur", "crystal"]
	assert_true(not Conditions.meets(planet.to_dict(), requires))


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
	return planet


func _senses(traits: Array) -> int:
	return traits.filter(func(entry: Dictionary) -> bool: return entry["kind"] == "sense").size()


func _ids(traits: Array) -> Array:
	var ids := {}
	for entry: Dictionary in traits:
		ids[entry["id"]] = true
	return ids.keys()
