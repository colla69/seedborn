extends "res://tests/test_case.gd"

const GlobeParams := preload("res://src/render/globe_params.gd")
const Planet := preload("res://src/world/planet.gd")


func test_molten_rock_sea_is_emissive() -> void:
	var values := GlobeParams.params(_planet({"liquid": "molten_rock"}), 1)
	assert_true(values["sea_emission"] > 0.0, "emission %s" % values["sea_emission"])
	assert_true(values["sea_level"] > 0.0)


func test_water_sea_does_not_glow() -> void:
	var values := GlobeParams.params(_planet({"liquid": "water"}), 1)
	assert_eq(values["sea_emission"], 0.0)


func test_no_liquid_has_no_sea() -> void:
	assert_eq(GlobeParams.params(_planet({"liquid": "none"}), 1)["sea_level"], 0.0)


func test_every_liquid_has_a_sea_look() -> void:
	for liquid: String in Planet.LIQUIDS:
		var values := GlobeParams.params(_planet({"liquid": liquid}), 1)
		assert_true(values["sea_color"] is Color, liquid)


func test_every_temperature_has_a_land_palette() -> void:
	for level: int in range(Planet.LEVEL_MIN, Planet.LEVEL_MAX + 1):
		var values := GlobeParams.params(_planet({"temperature": level}), 1)
		assert_true(values["land_low_color"] != values["land_high_color"], "level %d" % level)


func test_atmosphere_zero_has_no_haze() -> void:
	assert_eq(GlobeParams.params(_planet({"atmosphere": 0}), 1)["haze_strength"], 0.0)
	assert_true(GlobeParams.params(_planet({"atmosphere": 4}), 1)["haze_strength"] > 0.0)


func test_aurora_only_from_radiation_three() -> void:
	assert_eq(GlobeParams.params(_planet({"radiation": 2}), 1)["aurora_strength"], 0.0)
	assert_true(GlobeParams.params(_planet({"radiation": 3}), 1)["aurora_strength"] > 0.0)


func test_low_gravity_is_rougher_than_high_gravity() -> void:
	var low := GlobeParams.params(_planet({"gravity": 0}), 1)
	var high := GlobeParams.params(_planet({"gravity": 4}), 1)
	assert_true(low["relief_height"] > high["relief_height"])
	assert_true(low["relief_gain"] > high["relief_gain"])


func test_more_light_is_a_brighter_sun() -> void:
	var dim := GlobeParams.params(_planet({"light": 0}), 1)
	var bright := GlobeParams.params(_planet({"light": 4}), 1)
	assert_true(bright["sun_energy"] > dim["sun_energy"])


func test_same_seed_gives_same_noise_offset() -> void:
	var planet := _planet({})
	assert_eq(
		GlobeParams.params(planet, 42)["noise_offset"],
		GlobeParams.params(planet, 42)["noise_offset"]
	)
	assert_true(
		(
			GlobeParams.params(planet, 42)["noise_offset"]
			!= GlobeParams.params(planet, 43)["noise_offset"]
		)
	)


func _planet(overrides: Dictionary) -> Dictionary:
	var dict := {
		"temperature": 2,
		"light": 2,
		"gravity": 2,
		"radiation": 0,
		"atmosphere": 2,
		"liquid": "water",
		"geology": ["carbon", "iron"],
	}
	dict.merge(overrides, true)
	return dict
