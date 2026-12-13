extends "res://tests/test_case.gd"

const PlanetGlobeScene := preload("res://src/render/planet_globe.tscn")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const GlobeParams := preload("res://src/render/globe_params.gd")
const GlobeMap := preload("res://src/render/globe_map.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")


func test_show_planet_draws_the_region_map() -> void:
	var globe: Node3D = PlanetGlobeScene.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(globe)
	var planet := PlanetGenerator.generate(42, false)
	var map := RegionMap.generate(42, planet)
	globe.show_planet(planet, 42, map)
	var material: ShaderMaterial = globe.get_node("Globe").material_override
	var biome_map: ImageTexture = material.get_shader_parameter("biome_map")
	var colors := PlanetPalettes.base_colors(planet)
	assert_eq(biome_map.get_image().get_data(), GlobeMap.image(map, [], colors).get_data())
	assert_eq(material.get_shader_parameter("sea_level"), GlobeMap.sea_level(map, planet))
	var expected := GlobeParams.params(planet.to_dict(), 42)
	assert_eq(material.get_shader_parameter("haze_strength"), expected["haze_strength"])
	assert_eq(globe.get_node("Sun").light_energy, expected["sun_energy"])
	globe.free()


func test_show_planet_marks_where_the_species_lives() -> void:
	var globe: Node3D = PlanetGlobeScene.instantiate()
	var planet := PlanetGenerator.generate(7, false)
	var map := RegionMap.generate(7, planet)
	globe.show_planet(planet, 7, map, [3])
	var material: ShaderMaterial = globe.get_node("Globe").material_override
	var biome_map: ImageTexture = material.get_shader_parameter("biome_map")
	var colors := PlanetPalettes.base_colors(planet)
	assert_eq(biome_map.get_image().get_data(), GlobeMap.image(map, [3], colors).get_data())
	globe.free()
