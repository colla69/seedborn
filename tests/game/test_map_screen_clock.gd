## The map screen's clock: the speed buttons, what holds it, and the pace set on Debug.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const DebugScene := preload("res://src/main.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const ClockSettings := preload("res://src/game/clock_settings.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const PhoneUpright := preload("res://src/ui/phone_upright.gd")

const SETTINGS_PATH := "user://test_clock_settings.cfg"


func test_the_chosen_speed_is_marked_and_the_others_are_not() -> void:
	var screen := _open_answered(GameState.new_game(42, true))
	_expect_marked(screen, GameClock.SPEED_1X)
	for speed: int in GameClock.SPEEDS:
		_press(screen, speed)
		_expect_marked(screen, speed)
	screen.free()


func test_the_clock_runs_while_history_is_open() -> void:
	var game := GameState.new_game(42, true)
	game.events[0]["regions"].erase(game.start_region)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_10X)
	screen.get_node("%HistoryButton").pressed.emit()
	assert_true(screen.get_node("HistoryPanel").visible, "History is open")
	assert_true(screen.clock_runs(), "the clock runs while History is open")
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * MapClock.SLACK)
	assert_true(game.turn > 1, "years pass under History")
	screen.free()


func test_the_clock_runs_while_any_panel_or_the_menu_is_open() -> void:
	var opened := {
		"_history": "%HistoryButton",
		"_species_sheet": "%TopBar",
		"_voice_panel": "%VoiceButton",
		"_legend": "%LegendButton",
		"_hints": "%HintButton",
		"_burger_menu": "%BurgerButton",
	}
	for panel: String in opened:
		var screen := _open_answered(GameState.new_game(42, true))
		var opener: Control = screen.get_node(opened[panel])
		if opener.has_signal("stats_pressed"):
			opener.emit_signal("stats_pressed")
		else:
			(opener as Button).pressed.emit()
		assert_true((screen.get(panel) as Control).visible, "%s is open" % panel)
		assert_true(screen.clock_runs(), "the clock runs with %s open" % panel)
		screen.free()


func test_the_clock_runs_while_a_tree_detail_panel_is_open() -> void:
	var screen := _open_answered(GameState.new_game(42, true))
	screen.get_node("%EvolveButton").pressed.emit()
	var tree: Control = screen.shown_screen()
	tree.get_node("%TopBar").stats_pressed.emit()
	assert_true(tree.get("_species_sheet").visible, "the tree's Species sheet is open")
	assert_true(screen.clock_runs(), "the clock runs")
	screen.free()


func test_the_intro_holds_the_clock() -> void:
	var screen := _open_answered(GameState.new_game(42, true))
	screen.get_node("%IntroButton").pressed.emit()
	assert_true(screen.get("_intro").visible, "the intro is open")
	assert_true(not screen.clock_runs(), "the intro holds the clock")
	(screen.get("_intro") as Control).hide()
	assert_true(screen.clock_runs(), "closed, it lets the clock go")
	screen.free()


func test_the_globe_opens_over_the_map_and_the_clock_runs_on() -> void:
	var game := GameState.new_game(42, true)
	game.events[0]["regions"].erase(game.start_region)
	# Still, so no new event's choice closes the globe: the species would spread into one.
	game.instinct_acts = false
	var screen := _open_answered(game)
	screen.get_node("%GlobeButton").pressed.emit()
	var globe: Control = screen.get_node("GlobePreview")
	assert_true(screen.is_inside_tree(), "the map stays in the tree")
	assert_true(screen.clock_runs(), "the clock runs under the globe")
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * MapClock.SLACK)
	assert_true(game.turn > 1, "the year moves on")
	globe.get_node("%BackButton").pressed.emit()
	assert_true(
		not is_instance_valid(globe) or not globe.is_inside_tree(), "Back removes the globe"
	)
	assert_true(not screen.has_node("GlobePreview"), "the map shows again")
	var root := (Engine.get_main_loop() as SceneTree).root
	assert_true(root.get_child(root.get_child_count() - 1) == screen, "the same map screen")
	screen.free()


func test_the_globe_over_the_map_hides_it_behind_an_opaque_background() -> void:
	var game := GameState.new_game(42, true)
	game.events[0]["regions"].erase(game.start_region)
	# Still, so no new event's choice closes the globe: the species would spread into one.
	game.instinct_acts = false
	var screen := _open_answered(game)
	screen.get_node("%GlobeButton").pressed.emit()
	var globe: Control = screen.get_node("GlobePreview")
	var back: Node = globe.get_child(0, true)
	assert_true(back is ColorRect, "the globe page's backmost child is a background")
	assert_eq((back as ColorRect).color.a, 1.0, "the background is opaque")
	assert_eq((back as ColorRect).size, globe.size, "the background covers the page")
	screen.free()


func test_a_choice_that_opens_closes_the_globe() -> void:
	var game := GameState.new_game(42, true)
	game.events[0]["regions"].erase(game.start_region)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_10X)
	screen.get_node("%GlobeButton").pressed.emit()
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * 50)
	assert_true(screen.get_node("%ChoiceCard").visible, "a choice waits")
	assert_true(not screen.has_node("GlobePreview"), "the globe closed so the card shows")
	screen.free()


func test_a_long_frame_passes_no_more_than_a_short_one() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_10X)
	screen.call("_process", 3600.0)
	assert_eq(game.turn, 1, "an hour away runs no skip")
	assert_true(screen.get("_clock").years_into_skip() > 0.0, "but the clock ran")
	screen.free()


## Many skips' time in one call: a choice that opens at a skip's end stops the rest, and
## waits for its answer instead of being settled by the next skip.
func test_a_choice_that_opens_stops_the_rest_of_the_time() -> void:
	var game := GameState.new_game(42, true)
	# Seed 42's species cannot flee its first volcano, and would die under it before the
	# next choice: the volcano misses its start region.
	game.events[0]["regions"].erase(game.start_region)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_10X)
	var skips := 50
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * skips)
	assert_true(game.turn < skips + 1, "something stopped the clock")
	assert_true(screen.get_node("%ChoiceCard").visible, "a choice waits")
	assert_true(not screen.clock_runs(), "and holds the clock")
	screen.free()


func test_the_fight_confirmation_holds_the_clock() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var screen := _open(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	board.region_tapped.emit(FightGame.RIVAL_REGION)
	screen.get_node("%FightChoice").pressed.emit()
	assert_true(screen.get_node("%AttackConfirm").visible, "the losing attack asks first")
	screen.set("_choice_waits", false)
	assert_true(not screen.clock_runs(), "the confirmation holds the clock")
	screen.get_node("%AttackConfirm").visible = false
	assert_true(screen.clock_runs(), "and lets it go")
	screen.free()


func test_a_pause_the_player_chose_stays_after_a_panel_closes() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_PAUSED)
	screen.get_node("%HistoryButton").pressed.emit()
	screen.get_node("HistoryPanel").hide()
	assert_true(not screen.clock_runs(), "still paused")
	screen.pass_time(60.0)
	assert_eq(game.turn, 1, "no years pass")
	screen.free()


func test_a_sideways_phone_holds_the_clock_and_upright_it_runs_at_its_speed() -> void:
	var game := GameState.new_game(42, true)
	game.events[0]["regions"].erase(game.start_region)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_10X)
	PhoneUpright.stand_in_sideways = true
	assert_true(not screen.clock_runs(), "sideways holds the clock")
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * MapClock.SLACK)
	assert_eq(game.turn, 1, "no years pass sideways")
	PhoneUpright.stand_in_sideways = false
	assert_true(screen.clock_runs(), "upright, the clock runs")
	assert_eq(screen.get("_clock").speed, GameClock.SPEED_10X, "at the speed it had")
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * MapClock.SLACK)
	assert_true(game.turn > 1, "years pass again")
	screen.free()


func test_the_clock_is_kept_across_a_screen_swap() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_answered(game)
	_press(screen, GameClock.SPEED_5X)
	screen.pass_time(MapClock.step_seconds(screen) * 1.5)
	var years: float = screen.get("_clock").years_into_skip()
	assert_true(years > 0.0, "some years passed")
	screen.free()
	var next := _open(game)
	assert_eq(next.get("_clock").years_into_skip(), years, "the same place in the skip")
	assert_eq(next.get("_clock").speed, GameClock.SPEED_5X, "the same speed")
	_expect_marked(next, GameClock.SPEED_5X)
	next.free()


func test_the_pace_set_on_debug_is_saved_and_used_by_the_map() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	assert_eq(ClockSettings.pace(SETTINGS_PATH), GameClock.YEARS_PER_SECOND, "the default")
	var debug: Control = DebugScene.instantiate()
	debug.clock_settings_path = SETTINGS_PATH
	debug.start_with(42, true)
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(debug)
	debug.get_node("%PaceEdit").text = "50"
	debug.get_node("%BackButton").pressed.emit()
	assert_eq(ClockSettings.pace(SETTINGS_PATH), 50.0, "saved")
	var map: Control = root.get_child(root.get_child_count() - 1)
	assert_eq(map.get("_clock").years_per_second, 50.0, "the map runs at the saved pace")
	map.free()
	if is_instance_valid(debug):
		debug.free()


func test_a_pace_of_zero_or_text_is_not_saved() -> void:
	ClockSettings.save_pace(SETTINGS_PATH, 20.0)
	var debug: Control = DebugScene.instantiate()
	debug.clock_settings_path = SETTINGS_PATH
	debug.start_with(42, true)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	for typed: String in ["0", "-3", "fast"]:
		debug.get_node("%PaceEdit").text = typed
		debug.get_node("%PaceButton").pressed.emit()
		assert_eq(ClockSettings.pace(SETTINGS_PATH), 20.0, typed)
		assert_eq(debug.get_node("%PaceEdit").text, str(20.0), typed)
	debug.free()


func _expect_marked(screen: Control, chosen: int) -> void:
	var buttons: Dictionary = screen.get("_speed_buttons")
	for speed: int in buttons:
		assert_eq((buttons[speed] as Button).button_pressed, speed == chosen, "speed %d" % speed)


func _press(screen: Control, speed: int) -> void:
	var button: Button = screen.get("_speed_buttons")[speed]
	button.button_pressed = true
	button.pressed.emit()


## Seed 42 opens on a choice, which holds the clock: Stay answers it.
func _open_answered(game: RefCounted) -> Control:
	var screen := _open(game)
	screen.get_node("%StayButton").pressed.emit()
	return screen


func _open(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
