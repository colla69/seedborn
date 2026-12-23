extends "res://tests/test_case.gd"

const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")


func test_every_material_has_a_palette() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/trait_words.json")
	)
	assert_eq(words["materials"].size(), 30)
	for material: Dictionary in words["materials"]:
		var palette := CreaturePalettes.of(material["id"])
		assert_true(not palette.is_empty(), material["id"])
		assert_eq((palette[CreaturePalettes.SHELL] as Array).size(), 3, material["id"])
		assert_eq((palette[CreaturePalettes.FIN] as Array).size(), 2, material["id"])
	assert_eq(CreaturePalettes.TONES.size(), 30, "no palette for a material that is gone")


func test_frost_and_basalt_take_the_sketch_tones() -> void:
	assert_eq(CreaturePalettes.of("frost")[CreaturePalettes.BASE], Color("8fc3d8"))
	assert_eq(CreaturePalettes.of("basalt")[CreaturePalettes.GLOW], Color("ffc545"))


func test_a_drop_takes_the_shallows_of_its_planet() -> void:
	var water := PlanetGenerator.generate(1, true)
	water.liquid = "water"
	var methane := PlanetGenerator.generate(1, true)
	methane.liquid = "methane"
	var on_water := CreaturePalettes.for_drop(water)
	assert_true(
		on_water[CreaturePalettes.BASE] != CreaturePalettes.for_drop(methane)[CreaturePalettes.BASE]
	)


func test_a_mix_leans_each_tone_toward_the_other() -> void:
	var rust := CreaturePalettes.of("rust")
	var frost := CreaturePalettes.of("frost")
	var mixed := CreaturePalettes.mixed(rust, frost, 0.35)
	assert_eq(
		mixed[CreaturePalettes.DARK],
		(rust[CreaturePalettes.DARK] as Color).lerp(frost[CreaturePalettes.DARK], 0.35)
	)
	assert_eq(
		mixed[CreaturePalettes.SHELL][1],
		(rust[CreaturePalettes.SHELL][1] as Color).lerp(frost[CreaturePalettes.SHELL][1], 0.35)
	)
