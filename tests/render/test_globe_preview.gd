extends "res://tests/test_case.gd"

const GlobePreviewScene := preload("res://src/render/globe_preview.tscn")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const GlobeParams := preload("res://src/render/globe_params.gd")
const GlobeMap := preload("res://src/render/globe_map.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const RegionMap := preload("res://src/world/region_map.gd")


func test_entering_a_seed_shows_its_globe() -> void:
	var preview := _open_preview()
	_enter_seed(preview, "42")
	assert_eq(_shown_values(preview), _expected_values(42, false))
	preview.free()


func test_mild_toggle_shows_the_mild_globe() -> void:
	var preview := _open_preview()
	_enter_seed(preview, "42")
	preview.get_node("%MildToggle").button_pressed = true
	assert_eq(_shown_values(preview), _expected_values(42, true))
	preview.free()


func test_new_seed_then_known_seed_shows_the_same_globe_again() -> void:
	var preview := _open_preview()
	_enter_seed(preview, "42")
	var first := _shown_values(preview)
	preview.get_node("%NewSeedButton").pressed.emit()
	var new_seed: String = preview.get_node("%SeedEdit").text
	assert_true(new_seed.is_valid_int() and new_seed != "42", "new seed: %s" % new_seed)
	assert_true(_shown_values(preview) != first, "new seed shows a different globe")
	assert_eq(_shown_values(preview), _expected_values(new_seed.to_int(), false))
	_enter_seed(preview, "42")
	assert_eq(_shown_values(preview), first)
	preview.free()


func test_invalid_seed_keeps_the_current_globe() -> void:
	var preview := _open_preview()
	_enter_seed(preview, "42")
	_enter_seed(preview, "not a seed")
	assert_eq(preview.get_node("%SeedEdit").text, "42")
	assert_eq(_shown_values(preview), _expected_values(42, false))
	preview.free()


func test_dragging_turns_the_globe() -> void:
	var preview := _open_preview()
	var mesh: MeshInstance3D = preview.get_node("%PlanetGlobe/Globe")
	var before := mesh.rotation.y
	var drag := InputEventScreenDrag.new()
	drag.relative = Vector2(100, 0)
	preview.get_node("%GlobeView").gui_input.emit(drag)
	assert_true(not is_equal_approx(mesh.rotation.y, before), "touch drag turns the globe")
	var turned := mesh.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(-100, 0)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	preview.get_node("%GlobeView").gui_input.emit(motion)
	assert_true(not is_equal_approx(mesh.rotation.y, turned), "mouse drag turns the globe")
	preview.free()


func test_mouse_move_without_a_button_does_not_turn_the_globe() -> void:
	var preview := _open_preview()
	var mesh: MeshInstance3D = preview.get_node("%PlanetGlobe/Globe")
	var before := mesh.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 0)
	preview.get_node("%GlobeView").gui_input.emit(motion)
	assert_eq(mesh.rotation.y, before)
	preview.free()


func test_mouse_motion_made_from_a_touch_does_not_turn_the_globe_twice() -> void:
	var preview := _open_preview()
	var mesh: MeshInstance3D = preview.get_node("%PlanetGlobe/Globe")
	var before := mesh.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 0)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.device = InputEvent.DEVICE_ID_EMULATION
	preview.get_node("%GlobeView").gui_input.emit(motion)
	assert_eq(mesh.rotation.y, before)
	preview.free()


func _open_preview() -> Control:
	var preview: Control = GlobePreviewScene.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(preview)
	return preview


func _enter_seed(preview: Control, text: String) -> void:
	var edit: LineEdit = preview.get_node("%SeedEdit")
	edit.text = text
	edit.text_submitted.emit(text)


func _shown_values(preview: Control) -> Array:
	var material: ShaderMaterial = preview.get_node("%PlanetGlobe/Globe").material_override
	var biome_map: ImageTexture = material.get_shader_parameter("biome_map")
	return [
		biome_map.get_image().get_data(),
		material.get_shader_parameter("haze_strength"),
	]


func _expected_values(world_seed: int, mild: bool) -> Array:
	var planet := PlanetGenerator.generate(world_seed, mild)
	var values := GlobeParams.params(planet.to_dict(), world_seed)
	return [
		(
			GlobeMap
			. image(RegionMap.generate(world_seed, planet), [], PlanetPalettes.base_colors(planet))
			. get_data()
		),
		values["haze_strength"],
	]
