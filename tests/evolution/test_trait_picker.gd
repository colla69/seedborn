extends "res://tests/test_case.gd"

const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const SEED_COUNT := 1000


func test_every_planet_allows_life() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var possible := TraitPicker.possible_traits(planet, _chemistry_of(world_seed, planet))
			assert_true(
				possible.size() >= 3,
				"seed %d mild %s: %d traits" % [world_seed, mild, possible.size()]
			)
			assert_true(_senses(possible) >= 1, "seed %d mild %s: no sense" % [world_seed, mild])


func test_starting_traits_are_three_possible_ones_with_a_sense() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var chemistry_id := _chemistry_of(world_seed, planet)
			var tree := _tree(world_seed, planet, chemistry_id)
			var starting := TraitPicker.starting_traits(world_seed, tree)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_eq(starting.size(), 3, label)
			assert_true(_senses(starting) >= 1, label)
			assert_eq(_ids(starting).size(), 3, "%s: a trait was drawn twice" % label)
			for entry: Dictionary in starting:
				assert_true(tree.has(entry), "%s: %s is not in the tree" % [label, entry["id"]])


func test_most_starting_sets_hold_a_trait_of_their_own_chemistry() -> void:
	var sets := {}
	var with_own := {}
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var chemistry_id := _chemistry_of(world_seed, planet)
			var starting := TraitPicker.starting_traits(
				world_seed, _tree(world_seed, planet, chemistry_id)
			)
			sets[chemistry_id] = sets.get(chemistry_id, 0) + 1
			if starting.any(func(entry: Dictionary) -> bool: return _only_for(entry, chemistry_id)):
				with_own[chemistry_id] = with_own.get(chemistry_id, 0) + 1
	for entry: Dictionary in ChemistryPicker.all_chemistries():
		var id: String = entry["id"]
		assert_true(sets.get(id, 0) > 0, "no seed gave %s" % id)
		assert_true(
			with_own.get(id, 0) * 2 >= sets.get(id, 0),
			"%s: %d of %d sets hold one of its traits" % [id, with_own.get(id, 0), sets.get(id, 0)]
		)


func test_chemistry_traits_never_fit_another_chemistry() -> void:
	var planet := _planet(2, 2, 2, 2, 2, "none")
	for entry: Dictionary in ChemistryPicker.all_chemistries():
		var id: String = entry["id"]
		var possible := TraitPicker.possible_traits(planet, id)
		assert_true(possible.any(func(found: Dictionary) -> bool: return _only_for(found, id)), id)
		for found: Dictionary in possible:
			var requires: Dictionary = found["requires"]
			if requires.has(Conditions.CHEMISTRY_DIAL):
				assert_true(requires[Conditions.CHEMISTRY_DIAL]["any"].has(id), found["id"])


func test_same_seed_gives_same_starting_traits() -> void:
	var tree := TraitPicker.possible_traits(PlanetGenerator.generate(7, false), "iron")
	assert_eq(
		_ids(TraitPicker.starting_traits(7, tree)), _ids(TraitPicker.starting_traits(7, tree))
	)


func test_starting_traits_depend_on_the_seed() -> void:
	var tree := TraitPicker.possible_traits(_planet(2, 2, 2, 2, 2, "water"), "carbon")
	var seen := {}
	for world_seed in 20:
		seen[str(_ids(TraitPicker.starting_traits(world_seed, tree)))] = true
	assert_true(seen.size() > 1, "20 seeds gave one set of starting traits")


func test_possible_traits_follow_requires() -> void:
	var possible := TraitPicker.possible_traits(_planet(0, 0, 0, 0, 0, "ammonia"), "carbon")
	var ids := _ids(possible.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 1))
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
			"rock_licker",
			"jelly_body"
		]
	)


func test_each_silicon_world_has_a_trait_of_its_own() -> void:
	var lava := _ids(TraitPicker.possible_traits(_planet(4, 2, 2, 2, 2, "molten_rock"), "silicon"))
	var frozen := _ids(TraitPicker.possible_traits(_planet(0, 2, 2, 2, 2, "methane"), "silicon"))
	var dry := _ids(TraitPicker.possible_traits(_planet(2, 2, 2, 2, 2, "none"), "silicon"))
	assert_true(lava.has("magma_crust") and not frozen.has("magma_crust"), str(lava))
	assert_true(frozen.has("frost_chimes") and not dry.has("frost_chimes"), str(frozen))
	assert_true(dry.has("dust_grinder") and not lava.has("dust_grinder"), str(dry))


func test_silicon_life_never_lives_in_water_or_ammonia() -> void:
	for liquid: String in ["water", "ammonia"]:
		var planet := _planet(2, 2, 2, 2, 2, liquid)
		planet.geology = ["silicon"]
		var ids := ChemistryPicker.possible_chemistries(planet).map(
			func(entry: Dictionary) -> String: return entry["id"]
		)
		assert_true(not ids.has("silicon"), liquid)


func test_jelly_body_does_not_grow_under_crushing_gravity() -> void:
	var crushing := _planet(2, 2, 4, 2, 2, "water")
	assert_true(not _ids(TraitPicker.possible_traits(crushing, "carbon")).has("jelly_body"))


func test_soft_coat_does_not_grow_on_crystal_life() -> void:
	var cold := _planet(0, 0, 2, 0, 2, "ammonia")
	assert_true(not _ids(TraitPicker.possible_traits(cold, "crystal")).has("fluff_coat"))
	assert_true(_ids(TraitPicker.possible_traits(cold, "iron")).has("fluff_coat"))


func test_opposite_planets_share_fewer_than_half_their_traits() -> void:
	var dark_cold := _ids(TraitPicker.possible_traits(_planet(0, 0, 2, 0, 2, "ammonia"), "sulfur"))
	var bright_hot := _ids(TraitPicker.possible_traits(_planet(4, 4, 2, 4, 2, "none"), "silicon"))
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


func test_chemistry_condition_needs_one_of_its_chemistries() -> void:
	var requires := {"chemistry": {"any": ["iron", "copper"]}}
	assert_true(Conditions.meets({"chemistry": "copper"}, requires))
	assert_true(not Conditions.meets({"chemistry": "crystal"}, requires))


func _tree(world_seed: int, planet: Planet, chemistry_id: String) -> Array:
	return SkillTree.build(planet, chemistry_id, RegionMap.generate(world_seed, planet))


func _chemistry_of(world_seed: int, planet: Planet) -> String:
	return ChemistryPicker.chemistry(world_seed, planet)["id"]


func _only_for(entry: Dictionary, chemistry_id: String) -> bool:
	var requires: Dictionary = entry["requires"]
	return requires.get(Conditions.CHEMISTRY_DIAL, {}).get("any", []) == [chemistry_id]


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
