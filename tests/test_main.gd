extends "res://tests/test_case.gd"

const MainScene := preload("res://src/main.tscn")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const CLOCK_PATH := "user://test_main_clock.cfg"


func test_entering_a_seed_shows_its_planet() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	assert_eq(_dial_texts(screen), _expected_texts(42, false))
	screen.free()


func test_each_dial_row_shows_its_icon_before_the_name() -> void:
	var screen := _open_screen()
	_enter_seed(screen, "42")
	var planet := PlanetGenerator.generate(42, false)
	var rows := screen.get_node("%Dials").get_children()
	var first: String = rows[0].get_node("Name").text
	assert_true(first.begins_with(ConditionIcons.icon("temperature")), first)
	var liquid: String = rows[5].get_node("Name").text
	assert_true(liquid.begins_with(ConditionIcons.icon(planet.liquid)), liquid)
	var geology: String = rows[6].get_node("Name").text
	assert_true(geology.contains(ConditionIcons.icon(planet.geology[0])), geology)
	screen.free()


func test_the_screen_credits_the_icons() -> void:
	var screen := _open_screen()
	var credits: String = screen.get_node("%Credits").text
	assert_true(credits.begins_with("Credits"), credits)
	assert_true(credits.contains("game-icons.net") and credits.contains("CC BY 3.0"), credits)
	assert_true(credits.contains("delapouite") and credits.contains("sbed"), credits)
	screen.free()


## The headless run has no text-to-speech, so no voice is found.
func test_the_screen_shows_the_voice_status() -> void:
	var screen := _open_screen()
	var text: String = screen.get_node("%VoiceStatus").text
	for field: String in [
		"text-to-speech: no",
		"voices: 0 (0 English)",
		"voice picked: none",
		"last line: ",
		"unlocked by a tap: ",
	]:
		assert_true(text.contains(field), "%s in %s" % [field, text])
	screen.free()


func test_exports_carry_the_icon_credits() -> void:
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	for section: String in ["preset.0", "preset.1"]:
		var filter: String = presets.get_value(section, "include_filter")
		assert_true(filter.contains("assets/icons/CREDITS.md"), section)
		assert_true(
			filter.contains("assets/fonts/OFL.txt"), "%s carries the font licence" % section
		)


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
	assert_eq(screen.get_node("%StartingTraits").text, "starting: Seed of Life")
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


func test_without_a_report_the_report_block_is_hidden() -> void:
	var screen := _open_screen()
	assert_true(not screen.get_node("%ReportBlock").visible, "no report, no block")
	screen.free()


func test_debug_from_a_game_reports_that_game() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var map: Control = MapScreenScene.instantiate()
	map.start_with(game)
	root.add_child(map)
	map.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	var opened: Array[String] = []
	debug.open_url = func(url: String) -> void: opened.append(url)
	assert_true(debug.get_node("%ReportBlock").is_visible_in_tree(), "the block shows")
	debug.get_node("%ReportButton").pressed.emit()
	assert_eq(opened.size(), 1)
	var start := "https://github.com/colla69/seedborn/issues/new?title="
	assert_true(opened[0].begins_with(start), opened[0])
	var body := opened[0].get_slice("&body=", 1).uri_decode()
	assert_true(body.contains("seed: 42, mild: yes, year: 1,000, turn: 2"), body)
	debug.get_node("%CopyReportButton").pressed.emit()
	assert_eq(debug.get_node("%CopyReportButton").text, "Copied")
	map.free()
	debug.free()


func test_globe_then_back_keeps_the_report() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var screen: Control = MainScene.instantiate()
	screen.start_with(42, false)
	screen.keep_report({"seed": 42, "year": 3000})
	root.add_child(screen)
	screen.get_node("%GlobeButton").pressed.emit()
	var preview: Control = root.get_node("GlobePreview")
	preview.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("Main")
	assert_true(back.get_node("%ReportBlock").visible, "the block shows again")
	assert_eq(back.get("_report"), {"seed": 42, "year": 3000})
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


func test_add_points_gives_500_each_press_and_shows_the_total() -> void:
	var game := GameState.new_game(42, true)
	game.end_turn()
	var start: int = game.evolution_points
	var screen := _open_screen_on(game)
	var button: Button = screen.get_node("%AddPointsButton")
	assert_true(button.visible, "a running game shows the button")
	assert_eq(button.text, "Add 500 EP (you have %d)" % start)
	button.pressed.emit()
	assert_eq(game.evolution_points, start + 500)
	assert_eq(button.text, "Add 500 EP (you have %d)" % (start + 500))
	button.pressed.emit()
	assert_eq(game.evolution_points, start + 1000)
	screen.free()


func test_added_points_skip_the_history_and_the_clock_and_reach_the_map() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var before := _points_history(game)
	var start: int = game.evolution_points
	var screen := _open_screen_on(game)
	screen.clock_settings_path = CLOCK_PATH
	screen.get_node("%AddPointsButton").pressed.emit()
	assert_eq(_points_history(game), before, "no history, no clock")
	screen.get_node("%BackButton").pressed.emit()
	# The last child: a map another test file left in the tree has the same name.
	var map: Control = root.get_child(root.get_child_count() - 1)
	assert_true(map.get("_game") == game, "Back keeps the same game")
	assert_eq(map.get("_game").evolution_points, start + 500)
	screen.free()
	map.free()
	DirAccess.remove_absolute(CLOCK_PATH)


func test_add_points_shows_only_while_back_returns_to_the_game() -> void:
	var screen := _open_screen()
	assert_true(not screen.get_node("%AddPointsButton").visible, "no game, no button")
	screen.free()
	screen = _open_screen_on(GameState.new_game(42, true))
	var button: Button = screen.get_node("%AddPointsButton")
	_enter_seed(screen, "7")
	assert_true(not button.visible, "another seed")
	_enter_seed(screen, "42")
	assert_true(button.visible, "the game's seed again")
	screen.get_node("%MildToggle").button_pressed = false
	assert_true(not button.visible, "another Mild")
	screen.get_node("%MildToggle").button_pressed = true
	assert_true(button.visible, "the game's Mild again")
	screen.free()


func _open_screen_on(game: RefCounted) -> Control:
	var screen: Control = MainScene.instantiate()
	screen.start_with(game.world_seed, game.mild)
	screen.keep_game(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func _points_history(game: RefCounted) -> Array:
	return [
		game.turn,
		game.history.duplicate(true),
		game.last_base_points,
		game.last_pressure_points,
		game.last_survival_points,
		game.last_trait_points,
		game.last_record_points,
		game.last_step_points.duplicate(true),
	]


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
		texts.append((row.get_node("Name") as RichTextLabel).get_parsed_text().strip_edges())
	return texts


func _expected_texts(world_seed: int, mild: bool) -> Array[String]:
	var texts: Array[String] = []
	var planet := PlanetGenerator.generate(world_seed, mild).to_dict()
	for dial: String in planet:
		texts.append("%s: %s" % [dial, planet[dial]])
	return texts
