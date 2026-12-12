extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const BOOK_SCREEN_PATH := "res://src/story/book_screen.tscn"

const FitTraits := preload("res://tests/game/fit_traits.gd")


static func _fits() -> Dictionary:
	return FitTraits.full().merged({"id": "fits", "name": "Fits", "tier": 1})


## Fit below the break-even of the growth rule: the species shrinks there.
static func _poor() -> Dictionary:
	return FitTraits.at(20).merged({"id": "poor", "name": "Poor", "tier": 1})


static func _never() -> Dictionary:
	return FitTraits.none().merged({"id": "never", "name": "Never", "tier": 1})


func test_survival_line_shows_the_total_and_the_change_of_the_last_turn() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var survival: Label = screen.get_node("%TopBar/%Survival")
	assert_eq(survival.text, "Life: %s in 1 region" % GameState.grouped(game.total_population()))
	var before: int = game.total_population()
	_end_turn(screen)
	var after: int = game.total_population()
	assert_true(after != before, "the population changed")
	assert_eq(
		survival.text,
		(
			"Life: %s in %d %s %s%s"
			% [
				GameState.grouped(after),
				game.populations.size(),
				"region" if game.populations.size() == 1 else "regions",
				"+" if after >= before else "",
				GameState.grouped(after - before),
			]
		)
	)
	screen.free()


func test_survival_line_is_red_after_a_loss_only() -> void:
	var game := FitTraits.level_lands(GameState.new_game(42, true))
	game.tree = [_fits(), _poor()]
	game.unlocked = ["fits"] as Array[String]
	game.populations = {0: 5000}
	var screen := _open_screen(game)
	var survival: Label = screen.get_node("%TopBar/%Survival")
	_end_turn(screen)
	assert_true(not survival.has_theme_color_override("font_color"), "a gain is not red")
	game.unlocked = ["poor"] as Array[String]
	_end_turn(screen)
	assert_true(not game.populations.is_empty(), "poor land shrinks it but does not end it")
	assert_true(game.last_population_change < 0, "the population fell")
	assert_true(
		survival.text.ends_with(" " + GameState.grouped(game.last_population_change)), survival.text
	)
	assert_eq(survival.get_theme_color("font_color"), screen.get_node("%TopBar").LOSS_COLOR)
	screen.free()


func test_a_species_that_dies_out_opens_the_book_and_a_new_game_on_its_seed() -> void:
	var game := FitTraits.level_lands(GameState.new_game(42, true))
	game.tree = [_never()]
	game.unlocked = ["never"] as Array[String]
	game.populations = {0: 1}
	var screen := _open_screen(game)
	var root := (Engine.get_main_loop() as SceneTree).root
	_end_turn(screen)
	assert_true(game.populations.is_empty(), "the last population died")
	var book: Control = root.get_child(root.get_child_count() - 1)
	assert_eq(book.scene_file_path, BOOK_SCREEN_PATH)
	book.get_node("%NewGameButton").pressed.emit()
	var fresh: Control = root.get_child(root.get_child_count() - 1)
	assert_eq(fresh.scene_file_path, screen.scene_file_path)
	assert_eq(fresh._game.world_seed, 42)
	assert_eq(fresh._game.turn, 1)
	assert_eq(fresh._game.total_population(), GameState.START_POPULATION)
	fresh.free()
	book.free()
	screen.free()


func test_seed_42_shows_a_hint_after_the_first_turn() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	_end_turn(screen)
	var hint := TurnHint.text(game)
	assert_true(not hint.is_empty(), "seed 42 has a hint")
	var news: Label = screen.get_node("%EventNews")
	assert_true(news.visible and news.text.contains(hint), news.text)
	assert_true(screen.get_node("%TopBar/%Survival").text.begins_with("Life: "), "survival line")
	screen.free()


func test_tapping_a_region_tells_which_stats_it_grows_by() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(3)
	var info: String = screen.get_node("%Info").text
	var stats := TraitStats.of(game.species_traits())
	var grows_by := StatScore.heaviest_text(stats, StatScore.GROWTH, game.weights_of(3))
	assert_true(info.contains("Grows by: " + grows_by), info)
	screen.free()


func _end_turn(screen: Control) -> void:
	MapClock.run_skip(screen)


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
