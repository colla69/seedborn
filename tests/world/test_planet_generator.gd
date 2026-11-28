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
		assert_true(planet.liquid != "none", "seed %d: %s" % [seed_value, planet.to_dict()])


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
			"liquid": "none",
		}
	)
	assert_eq(
		PlanetGenerator.generate(42, true).to_dict(),
		{
			"temperature": 1,
			"light": 1,
			"gravity": 1,
			"radiation": 1,
			"atmosphere": 2,
			"liquid": "water",
		}
	)
