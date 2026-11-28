extends "res://tests/test_case.gd"

const PlanetGlobeScene := preload("res://src/render/planet_globe.tscn")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const GlobeParams := preload("res://src/render/globe_params.gd")


func test_show_planet_sets_the_shader_values() -> void:
	var globe: Node3D = PlanetGlobeScene.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(globe)
	var planet := PlanetGenerator.generate(42, false).to_dict()
	globe.show_planet(planet, 42)
	var expected := GlobeParams.params(planet, 42)
	var material: ShaderMaterial = globe.get_node("Globe").material_override
	assert_eq(material.get_shader_parameter("noise_offset"), expected["noise_offset"])
	assert_eq(material.get_shader_parameter("sea_level"), expected["sea_level"])
	assert_eq(globe.get_node("Sun").light_energy, expected["sun_energy"])
	globe.free()


func test_two_globes_show_their_own_planet() -> void:
	var first: Node3D = PlanetGlobeScene.instantiate()
	var second: Node3D = PlanetGlobeScene.instantiate()
	first.show_planet(PlanetGenerator.generate(1, false).to_dict(), 1)
	second.show_planet(PlanetGenerator.generate(2, false).to_dict(), 2)
	var first_material: ShaderMaterial = first.get_node("Globe").material_override
	var second_material: ShaderMaterial = second.get_node("Globe").material_override
	assert_true(
		(
			first_material.get_shader_parameter("noise_offset")
			!= second_material.get_shader_parameter("noise_offset")
		)
	)
	first.free()
	second.free()


func test_show_planet_works_before_the_globe_enters_the_tree() -> void:
	var globe: Node3D = PlanetGlobeScene.instantiate()
	globe.show_planet(PlanetGenerator.generate(7, false).to_dict(), 7)
	var material: ShaderMaterial = globe.get_node("Globe").material_override
	assert_eq(
		material.get_shader_parameter("noise_offset"),
		GlobeParams.params(PlanetGenerator.generate(7, false).to_dict(), 7)["noise_offset"]
	)
	globe.free()
