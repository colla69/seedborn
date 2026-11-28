extends "res://tests/test_case.gd"

const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")


func test_same_seed_gives_same_planet() -> void:
	for mild: bool in [false, true]:
		assert_eq(
			PlanetGenerator.generate(42, mild).to_dict(),
			PlanetGenerator.generate(42, mild).to_dict()
		)


func test_thousand_seeds_give_at_least_fifty_planets() -> void:
	var seen := {}
	for seed_value in 1000:
		seen[PlanetGenerator.generate(seed_value, false).to_dict()] = true
	assert_true(seen.size() >= 50, "got %d different planets" % seen.size())


func test_full_range_planets_stay_in_bounds() -> void:
	for seed_value in 1000:
		var planet := PlanetGenerator.generate(seed_value, false)
		for level in planet.levels():
			assert_true(
				level >= Planet.LEVEL_MIN and level <= Planet.LEVEL_MAX,
				"seed %d: %s" % [seed_value, planet.to_dict()]
			)
		assert_true(planet.liquid in Planet.LIQUIDS, "seed %d: %s" % [seed_value, planet.to_dict()])


func test_mild_planets_stay_in_mild_range() -> void:
	for seed_value in 1000:
		var planet := PlanetGenerator.generate(seed_value, true)
		for level in planet.levels():
			assert_true(level >= 1 and level <= 3, "seed %d: %s" % [seed_value, planet.to_dict()])
		assert_true(
			planet.liquid in ["water", "ammonia", "methane"],
			"seed %d: %s" % [seed_value, planet.to_dict()]
		)


func test_mild_planet_is_the_wild_planet_softened() -> void:
	for seed_value in 1000:
		var wild := PlanetGenerator.generate(seed_value, false)
		var mild := PlanetGenerator.generate(seed_value, true)
		var label := "seed %d: wild %s mild %s" % [seed_value, wild.to_dict(), mild.to_dict()]
		for dial: String in Planet.LEVEL_DIALS:
			assert_eq(mild.get(dial), clampi(wild.get(dial), 1, 3), label)
		assert_eq(mild.geology, wild.geology, label)
		if wild.liquid in ["water", "ammonia", "methane"]:
			assert_eq(mild.liquid, wild.liquid, label)
		else:
			# Water fits every mild temperature and comes first, so it replaces lava and none.
			assert_eq(mild.liquid, "water", label)


func test_every_liquid_fits_its_temperature() -> void:
	var allowed := {
		"methane": [0, 1],
		"ammonia": [0, 1, 2],
		"water": [1, 2, 3],
		"molten_rock": [4],
		"none": [0, 1, 2, 3, 4],
	}
	for seed_value in 1000:
		for mild: bool in [false, true]:
			var planet := PlanetGenerator.generate(seed_value, mild)
			assert_true(
				allowed[planet.liquid].has(planet.temperature),
				"seed %d mild %s: %s" % [seed_value, mild, planet.to_dict()]
			)


func test_geology_has_two_or_three_different_materials() -> void:
	for seed_value in 1000:
		for mild: bool in [false, true]:
			var planet := PlanetGenerator.generate(seed_value, mild)
			var label := "seed %d mild %s: %s" % [seed_value, mild, planet.to_dict()]
			var distinct := {}
			for material: String in planet.geology:
				assert_true(material in Planet.MATERIALS, label)
				distinct[material] = true
			assert_true(planet.geology.size() >= 2 and planet.geology.size() <= 3, label)
			assert_eq(distinct.size(), planet.geology.size(), label)


func test_thousand_seeds_show_every_liquid_and_material() -> void:
	var liquids := {}
	var materials := {}
	for seed_value in 1000:
		var planet := PlanetGenerator.generate(seed_value, false)
		liquids[planet.liquid] = true
		for material: String in planet.geology:
			materials[material] = true
	for liquid: String in Planet.LIQUIDS:
		assert_true(liquids.has(liquid), "no planet has %s" % liquid)
	for material: String in Planet.MATERIALS:
		assert_true(materials.has(material), "no planet is rich in %s" % material)


## Pins the planet for seed 42. If this fails, every shared seed now gives a different
## planet: stop and decide before changing these values.
func test_output_is_pinned() -> void:
	assert_eq(
		PlanetGenerator.generate(42, false).to_dict(),
		{
			"temperature": 1,
			"light": 4,
			"gravity": 0,
			"radiation": 0,
			"atmosphere": 4,
			"liquid": "methane",
			"geology": ["sulfur", "silicon", "iron"],
		}
	)
	assert_eq(
		PlanetGenerator.generate(42, true).to_dict(),
		{
			"temperature": 1,
			"light": 3,
			"gravity": 1,
			"radiation": 1,
			"atmosphere": 3,
			"liquid": "methane",
			"geology": ["sulfur", "silicon", "iron"],
		}
	)
