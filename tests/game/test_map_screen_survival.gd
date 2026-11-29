extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const FitReport := preload("res://src/game/fit_report.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")

const FITS := {"id": "fits", "name": "Fits", "tier": 1, "requires": {}}
const NEVER := {"id": "never", "name": "Never", "tier": 1, "requires": {"light": {"min": 9}}}


func test_survival_line_shows_the_total_and_the_change_of_the_last_turn() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var survival: Label = screen.get_node("%Survival")
	assert_eq(survival.text, "Life: %d in 1 region" % game.total_population())
	var before: int = game.total_population()
	_end_turn(screen)
	var after: int = game.total_population()
	assert_true(after != before, "the population changed")
	assert_eq(
		survival.text,
		(
			"Life: %d in %d %s %+d"
			% [
				after,
				game.populations.size(),
				"region" if game.populations.size() == 1 else "regions",
				after - before,
			]
		)
	)
	screen.free()


func test_survival_line_is_red_after_a_loss_only() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [FITS, NEVER]
	game.unlocked = ["fits"] as Array[String]
	game.populations = {0: 50}
	var screen := _open_screen(game)
	var survival: Label = screen.get_node("%Survival")
	_end_turn(screen)
	assert_true(not survival.has_theme_color_override("font_color"), "a gain is not red")
	game.unlocked = ["fits", "never", "never", "never"] as Array[String]
	_end_turn(screen)
	assert_true(game.last_population_change < 0, "the population fell")
	assert_true(survival.text.ends_with(" %d" % game.last_population_change), survival.text)
	assert_eq(survival.get_theme_color("font_color"), screen.LOSS_COLOR)
	screen.free()


func test_a_species_that_dies_out_gets_the_news_and_a_new_game_on_its_seed() -> void:
	var game := GameState.new_game(42, true)
	game.tree = [NEVER]
	game.unlocked = ["never"] as Array[String]
	game.populations = {0: 1}
	var screen := _open_screen(game)
	_end_turn(screen)
	assert_true(game.populations.is_empty(), "the last population died")
	var news: Label = screen.get_node("%EventNews")
	assert_true(news.text.contains("Your life died out on turn 1"), news.text)
	var new_game: Button = screen.get_node("%NewGameButton")
	assert_true(new_game.visible, "new game button")
	assert_true(not screen.get_node("%EndTurnButton").visible, "no more turns")
	var root := (Engine.get_main_loop() as SceneTree).root
	new_game.pressed.emit()
	var fresh: Control = root.get_child(root.get_child_count() - 1)
	assert_true(fresh != screen and fresh.scene_file_path == screen.scene_file_path, "map screen")
	assert_eq(fresh._game.world_seed, 42)
	assert_eq(fresh._game.turn, 1)
	assert_eq(fresh._game.total_population(), GameState.START_POPULATION)
	fresh.free()
	screen.free()


func test_seed_42_shows_a_hint_after_the_first_turn() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	_end_turn(screen)
	var hint := TurnHint.text(game)
	assert_true(not hint.is_empty(), "seed 42 has a hint")
	var news: Label = screen.get_node("%EventNews")
	assert_true(news.visible and news.text.contains(hint), news.text)
	assert_true(screen.get_node("%Survival").text.begins_with("Life: "), "survival line")
	screen.free()


func test_tapping_a_region_tells_which_traits_fit_it() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(3)
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains(FitReport.reasons(game, 3)), info)
	screen.free()


func _end_turn(screen: Control) -> void:
	screen.get_node("%EndTurnButton").pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
