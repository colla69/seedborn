extends "res://tests/test_case.gd"

const MainScene := preload("res://src/main.tscn")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")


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


func test_screen_lists_possible_and_starting_traits() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	var planet := PlanetGenerator.generate(42, false)
	var chemistry_id: String = ChemistryPicker.chemistry(42, planet)["id"]
	assert_eq(
		screen.get_node("%PossibleTraits").text,
		"possible: %s" % _names(TraitPicker.possible_traits(planet, chemistry_id))
	)
	assert_eq(
		screen.get_node("%StartingTraits").text,
		"starting: %s" % _names(TraitPicker.starting_traits(42, planet, chemistry_id))
	)
	screen.free()


func test_screen_shows_the_chemistry_and_the_possible_ones() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	var planet := PlanetGenerator.generate(42, false)
	var chemistry := ChemistryPicker.chemistry(42, planet)
	assert_eq(
		screen.get_node("%Chemistry").text,
		"chemistry: %s — %s" % [chemistry["name"], chemistry["description"]]
	)
	assert_eq(
		screen.get_node("%PossibleChemistries").text,
		"possible chemistries: %s" % _names(ChemistryPicker.possible_chemistries(planet))
	)
	screen.free()


func test_globe_then_back_keeps_the_seed_and_the_mild_setting() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var screen := _open_screen()
	_enter_seed(screen, "42")
	screen.get_node("%MildToggle").button_pressed = true
	screen.get_node("%GlobeButton").pressed.emit()
	var preview: Control = root.get_node("GlobePreview")
	assert_eq(preview.get_node("%SeedEdit").text, "42")
	assert_true(preview.get_node("%MildToggle").button_pressed, "preview keeps Mild")
	preview.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("Main")
	assert_eq(back.get_node("%SeedEdit").text, "42")
	assert_true(back.get_node("%MildToggle").button_pressed, "debug screen keeps Mild")
	assert_eq(_dial_texts(back), _expected_texts(42, true))
	screen.free()
	preview.free()
	back.free()


func test_a_drag_that_starts_on_a_button_scrolls_and_does_not_press_it() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	await DragInput.lay_out()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var start := (screen.get_node("%NewSeedButton") as Control).get_global_rect().get_center()
	await DragInput.drag(start, start + Vector2(0, -200))
	assert_eq(scroll.scroll_vertical, 200)
	assert_eq(screen.get_node("%SeedEdit").text, "42", "New seed not pressed")
	screen.free()


func _names(traits: Array) -> String:
	return ", ".join(traits.map(func(entry: Dictionary) -> String: return entry["name"]))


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
