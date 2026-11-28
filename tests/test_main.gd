extends "res://tests/test_case.gd"

const MainScene := preload("res://src/main.tscn")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")


func test_entering_a_seed_shows_its_planet() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	assert_eq(_dial_texts(screen), _expected_texts(42, false))
	screen.free()


func test_mild_toggle_shows_the_mild_planet() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	screen.get_node("%MildToggle").button_pressed = true
	assert_eq(_dial_texts(screen), _expected_texts(42, true))
	screen.free()


func test_new_seed_then_known_seed_shows_the_same_planet_again() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	var first := _dial_texts(screen)
	screen.get_node("%NewSeedButton").pressed.emit()
	var new_seed: String = screen.get_node("%SeedEdit").text
	assert_true(new_seed.is_valid_int() and new_seed != "42", "new seed: %s" % new_seed)
	assert_eq(_dial_texts(screen), _expected_texts(new_seed.to_int(), false))
	_enter_seed(screen, "42")
	assert_eq(_dial_texts(screen), first)
	screen.free()


func test_invalid_seed_keeps_the_current_planet() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	_enter_seed(screen, "not a seed")
	assert_eq(screen.get_node("%SeedEdit").text, "42")
	assert_eq(_dial_texts(screen), _expected_texts(42, false))
	screen.free()


func _open_screen() -> Control:
	var screen: Control = MainScene.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func _enter_seed(screen: Control, text: String) -> void:
	var edit: LineEdit = screen.get_node("%SeedEdit")
	edit.text = text
	edit.text_submitted.emit(text)


func _dial_texts(screen: Control) -> Array[String]:
	var texts: Array[String] = []
	for row in screen.get_node("%Dials").get_children():
		texts.append(row.get_node("Name").text)
	return texts


func _expected_texts(world_seed: int, mild: bool) -> Array[String]:
	var texts: Array[String] = []
	var planet := PlanetGenerator.generate(world_seed, mild).to_dict()
	for dial: String in planet:
		texts.append("%s: %s" % [dial, planet[dial]])
	return texts
