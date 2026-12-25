extends "res://tests/test_case.gd"

const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")


func test_a_drop_takes_the_shallows_of_its_planet() -> void:
	var water := PlanetGenerator.generate(1, true)
	water.liquid = "water"
	var methane := PlanetGenerator.generate(1, true)
	methane.liquid = "methane"
	var on_water := CreaturePalettes.for_drop(water)
	assert_true(
		on_water[CreaturePalettes.BASE] != CreaturePalettes.for_drop(methane)[CreaturePalettes.BASE]
	)


func test_the_skin_runs_from_the_lightest_shallows_to_below_the_darkest() -> void:
	var planet := PlanetGenerator.generate(1, true)
	var shallows: Array = PlanetPalettes.for_planet(planet)["shallows"]
	var palette := CreaturePalettes.for_drop(planet)
	assert_eq(palette[CreaturePalettes.LIGHT], shallows[-1])
	assert_eq(palette[CreaturePalettes.BASE], shallows[2])
	assert_eq(palette[CreaturePalettes.DARK], (shallows[0] as Color).darkened(0.35))
