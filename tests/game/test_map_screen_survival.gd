extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TideBox := preload("res://src/ui/tide_box.gd")
const BOOK_SCREEN_PATH := "res://src/story/book_screen.tscn"
const Book := preload("res://src/story/book.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const TapGuard := preload("res://src/ui/tap_guard.gd")
const EndInfo := preload("res://src/game/end_info.gd")

const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")


static func _fits() -> Dictionary:
	return FitTraits.full().merged({"id": "fits", "name": "Fits", "tier": 1})


## Fit below the break-even of the growth rule: the species shrinks there.
static func _poor() -> Dictionary:
	return FitTraits.at(20).merged({"id": "poor", "name": "Poor", "tier": 1})


static func _never() -> Dictionary:
	return FitTraits.none().merged({"id": "never", "name": "Never", "tier": 1, "kind": "body"})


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
	var game := FitTraits.level_lands(OpenMap.home_everywhere(GameState.new_game(42, true)))
	game.trait_entries = [_fits(), _poor()]
	game.unlocked = ["fits"] as Array[String]
	game.three._changed()
	game.populations = {0: 5000}
	var screen := _open_screen(game)
	var survival: Label = screen.get_node("%TopBar/%Survival")
	_end_turn(screen)
	assert_true(not survival.has_theme_color_override("font_color"), "a gain is not red")
	game.unlocked = ["poor"] as Array[String]
	game.three._changed()
	_end_turn(screen)
	assert_true(not game.populations.is_empty(), "poor land shrinks it but does not end it")
	assert_true(game.last_population_change < 0, "the population fell")
	assert_true(
		survival.text.ends_with(" " + GameState.grouped(game.last_population_change)), survival.text
	)
	assert_eq(survival.get_theme_color("font_color"), screen.get_node("%TopBar").LOSS_COLOR)
	screen.free()


func test_a_species_that_dies_out_keeps_the_map_until_the_book_is_asked_for() -> void:
	var game := _dying_game()
	var screen := _open_screen(game)
	var root := (Engine.get_main_loop() as SceneTree).root
	_end_turn(screen)
	assert_true(game.populations.is_empty(), "the last population died")
	_assert_end_panel(screen, "after the last turn")
	assert_eq(root.get_child(root.get_child_count() - 1), screen, "the map stays")
	screen.get_node("%EndBookButton").pressed.emit()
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


## The step named on the end panel is one of the Senses tree, which the tree screen does
## not open on by itself.
func test_a_trait_that_could_have_helped_opens_the_tree_over_the_end_panel() -> void:
	var game := _dying_game()
	var id: String = game.three.growth.choices("senses")[0]["id"]
	var entry := {"id": id, "name": game.three.name_of(id), "biome": "", "short": 0}
	var remedy := {"entry": entry, "left": 2600, "without": 1100, "short": 0}
	game.decline.remedies[0] = {"region_id": 0, "remedies": [remedy]}
	var screen := _open_screen(game)
	_end_turn(screen)
	assert_true(screen.get_node("%EndMissedTitle").visible, "the heading shows")
	var buttons: Array[Node] = screen.get_node("%EndMissed").get_children()
	assert_eq(buttons.size(), 1)
	var button: Button = buttons[0]
	assert_eq(button.text, EndInfo.missed_text(game, game.decline.missed(game)[0]))
	var start := "%s: 2,600 alive in place of 1,100 in the " % entry["name"]
	assert_true(button.text.begins_with(start), button.text)
	assert_true(button.disabled, "held by the tap guard as it shows")
	button.pressed.emit()
	var tree: Control = screen.get("_tree_screen")
	assert_true(tree != null, "the tree opens")
	assert_eq(tree.tab(), "senses", "on the tree of %s" % id)
	var panel: Control = screen.get_node("%EndPanel")
	assert_true(tree.get_index() > panel.get_index(), "over the panel")
	tree.closed.emit()
	assert_eq(screen.get("_tree_screen"), null, "the tree closed")
	_assert_end_panel(screen, "after the tree")
	var root := (Engine.get_main_loop() as SceneTree).root
	screen.get_node("%EndBookButton").pressed.emit()
	var book: Control = root.get_child(root.get_child_count() - 1)
	assert_eq(book.scene_file_path, BOOK_SCREEN_PATH)
	book.free()
	screen.free()


func test_without_a_trait_that_could_have_helped_the_heading_hides() -> void:
	var screen := _open_screen(_dying_game())
	_end_turn(screen)
	assert_true(not screen.get_node("%EndMissedTitle").visible, "no heading")
	assert_true(not screen.get_node("%EndMissed").visible, "no buttons")
	screen.free()


## Wherever the player was, the end closes it and the panel lies on the bare map.
func test_the_end_closes_the_tree_the_globe_and_history() -> void:
	var cases: Dictionary = {
		"tree": "%EvolveButton",
		"globe": "%GlobeButton",
		"history": "%HistoryButton",
	}
	for label: String in cases:
		var game := _dying_game()
		var screen := _open_screen(game)
		screen.get_node(cases[label]).pressed.emit()
		_end_turn(screen)
		assert_true(game.populations.is_empty(), "%s: the last population died" % label)
		assert_eq(screen.get("_tree_screen"), null, "%s: the tree closed" % label)
		assert_eq(screen.get("_globe_page"), null, "%s: the globe closed" % label)
		assert_true(not screen.get_node("HistoryPanel").visible, "%s: history closed" % label)
		assert_true(screen.get_node("Margin").visible, "%s: the map shows" % label)
		_assert_end_panel(screen, label)
		screen.free()


func test_time_stands_still_after_the_end() -> void:
	var game := _dying_game()
	var screen := _open_screen(game)
	_end_turn(screen)
	assert_true(game.populations.is_empty(), "the last population died")
	var turn: int = game.turn
	var year: String = screen.get_node("%TopBar").get_node("%Turn").text
	assert_true(not screen.clock_runs(), "the clock stops")
	screen.pass_time(MapClock.step_seconds(screen) * GameState.SKIP_STEPS * 3)
	assert_eq(game.turn, turn)
	assert_eq(screen.get_node("%TopBar").get_node("%Turn").text, year)
	screen.free()


func test_a_map_screen_opened_on_an_ended_game_shows_the_end_panel() -> void:
	var game := _dying_game()
	var first := _open_screen(game)
	_end_turn(first)
	first.free()
	assert_true(game.populations.is_empty(), "the last population died")
	var screen := _open_screen(game)
	_assert_end_panel(screen, "opened again")
	screen.free()


func test_the_end_button_and_new_game_wait_a_moment_before_they_take_a_tap() -> void:
	var game := _dying_game()
	var screen := _open_screen(game)
	var root := (Engine.get_main_loop() as SceneTree).root
	_end_turn(screen)
	var end_button: Button = screen.get_node("%EndBookButton")
	assert_true(end_button.disabled, "End: disabled as it shows")
	await root.get_tree().create_timer(TapGuard.TAP_GUARD_SECONDS + 0.1).timeout
	assert_true(not end_button.disabled, "End: enabled after the guard")
	end_button.pressed.emit()
	var book: Control = root.get_child(root.get_child_count() - 1)
	var new_game: Button = book.get_node("%NewGameButton")
	assert_true(new_game.disabled, "New game: disabled as it shows")
	await root.get_tree().create_timer(TapGuard.TAP_GUARD_SECONDS + 0.1).timeout
	assert_true(not new_game.disabled, "New game: enabled after the guard")
	book.free()
	# The swap to the book queued the map's freeing, and the frames waited on freed it.
	assert_true(not is_instance_valid(screen), "the map is gone")


## A screen freed before the guard is over leaves nothing to fail when the second ends.
func test_a_screen_freed_inside_the_tap_guard_is_fine() -> void:
	var game := _dying_game()
	var screen := _open_screen(game)
	var root := (Engine.get_main_loop() as SceneTree).root
	_end_turn(screen)
	screen.free()
	await root.get_tree().create_timer(TapGuard.TAP_GUARD_SECONDS + 0.1).timeout
	assert_true(true, "no error")


## The Spark of Mind ends chapter 1: the turn ends as usual, then the book opens and closes
## on a species that woke.
func test_a_species_that_evolves_the_spark_of_mind_opens_the_book_at_the_end_of_the_turn() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var root := (Engine.get_main_loop() as SceneTree).root
	game.unlocked.append(HeldTraits.SPARK_ID)
	assert_eq(
		root.get_child(root.get_child_count() - 1), screen, "the map stays until the turn ends"
	)
	_end_turn(screen)
	assert_true(not game.populations.is_empty(), "the species lives")
	var book: Control = root.get_child(root.get_child_count() - 1)
	assert_eq(book.scene_file_path, BOOK_SCREEN_PATH)
	var pages: Array[Node] = book.get_node("%Pages").get_children()
	var woke: Array = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))[Book.WOKE]
	# New game follows the last paragraph.
	assert_eq(pages[-1], book.get_node("%NewGameButton"))
	var last_text: String = (pages[-2] as Label).text
	assert_true(woke.any(func(line: String) -> bool: return last_text.ends_with(line)), last_text)
	book.free()
	screen.free()


## Seed 42 has a hint after its first turn: Hints lists it, the news above the map does not.
func test_seed_42_lists_its_hint_in_hints_not_in_the_news() -> void:
	var game := GameState.new_game(42, true)
	# Still, so no new event's choice stops the clock: the species would spread into one.
	game.instinct_acts = false
	var screen := _open_screen(game)
	_end_turn(screen)
	var hint := TurnHint.text(game)
	assert_true(not hint.is_empty(), "seed 42 has a hint")
	var news: String = screen.get_node("%EventNews").text
	assert_true(not news.contains(hint), news)
	assert_true(screen.get_node("%HintDot").visible, "the dot on Hints")
	screen.get_node("%HintButton").pressed.emit()
	var panel: Control = screen.get_node("HintPanel")
	assert_true(panel.visible, "the Hints popup opens")
	assert_true(panel.lines().has(hint), "%s" % [panel.lines()])
	assert_true(screen.clock_runs(), "the clock runs while Hints is open")
	screen.get_node("%HintButton").pressed.emit()
	assert_true(not panel.visible, "a second tap closes it")
	assert_true(screen.get_node("%TopBar/%Survival").text.begins_with("Life: "), "survival line")
	screen.free()


func test_the_evolve_badge_shows_while_the_species_can_evolve() -> void:
	var game := _game_with_a_spare_trait()
	game.evolution_points = 12
	var screen := _open_screen(game)
	var badge: Control = screen.get_node("%EvolveBadge")
	assert_true(TurnHint.can_evolve(game), "12 EP pays for the spare trait")
	assert_true(badge.visible, "the badge shows")
	assert_eq(badge.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	var dot: StyleBoxFlat = badge.get_theme_stylebox("panel")
	assert_eq(dot.bg_color, PlanetPalette.current()["background"], "the planet's background")
	# The dot sits on the Evolve button, so it must stand out from the button's fill.
	var evolve: Button = screen.get_node("%EvolveButton")
	var fill: Color = (evolve.get_theme_stylebox("normal") as TideBox).fill
	assert_true(
		absf(fill.get_luminance() - dot.bg_color.get_luminance()) > 0.4,
		"the dot stands out on the Evolve button"
	)
	screen.free()


## The Hint dot sits on a glass button, not on the yellow Evolve fill, so the dark
## Evolve dot would vanish there: it keeps its own box.
func test_the_hint_dot_stands_out_on_the_hint_button() -> void:
	var screen := _open_screen(_game_with_a_spare_trait())
	var dot: StyleBoxFlat = screen.get_node("%HintDot").get_theme_stylebox("panel")
	var hint: Button = screen.get_node("%HintButton")
	var fill: Color = (hint.get_theme_stylebox("normal") as TideBox).fill
	assert_true(
		absf(fill.get_luminance() - dot.bg_color.get_luminance()) > 0.4,
		"the dot stands out on the Hint button"
	)
	screen.free()


func test_the_evolve_badge_hides_with_0_ep() -> void:
	var game := _game_with_a_spare_trait()
	game.evolution_points = 0
	var screen := _open_screen(game)
	assert_true(not TurnHint.can_evolve(game), "0 EP pays for nothing")
	assert_true(not screen.get_node("%EvolveBadge").visible, "the badge hides")
	screen.free()


## The badge follows the EP on each step of the clock, not only at the end of a skip.
func test_the_evolve_badge_hides_on_a_step_once_the_ep_are_gone() -> void:
	var game := _game_with_a_spare_trait()
	game.evolution_points = 12
	var screen := _open_screen(game)
	game.evolution_points = 0
	screen._on_step_ran()
	assert_true(not screen.get_node("%EvolveBadge").visible, "the badge hides after a step")
	screen.free()


## Seed 42 whose species holds one fitting trait, with one tier 1 trait left to unlock.
func _game_with_a_spare_trait() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.trait_entries = [_fits(), {"id": "spare", "name": "Spare", "tier": 1, "requires": {}}]
	game.unlocked = ["fits"] as Array[String]
	return game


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


## A species of one on lands it never fits: it dies out on its next turn.
func _dying_game() -> RefCounted:
	var game := FitTraits.level_lands(GameState.new_game(42, true))
	game.trait_entries = [_never()]
	game.unlocked = ["never"] as Array[String]
	game.populations = {0: 1}
	return game


func _assert_end_panel(screen: Control, label: String) -> void:
	var game: RefCounted = screen.get("_game")
	assert_true(screen.get_node("%EndPanel").visible, "%s: the end panel shows" % label)
	assert_eq(screen.get_child(-1), screen.get_node("%EndPanel"), "%s: on top" % label)
	assert_eq(screen.get_node("%EndTitle").text, "The %s have died out" % game.species_name, label)
	var texts := {
		"%EndFall": EndInfo.fall_text(game),
		"%EndCauses": EndInfo.causes_text(game),
		"%EndWhy": EndInfo.why_text(game),
	}
	for path: String in texts:
		var shown: Label = screen.get_node(path)
		assert_true(not shown.text.is_empty() and shown.visible, "%s: %s shows" % [label, path])
		assert_eq(shown.text, texts[path], "%s: %s" % [label, path])
	assert_true(not screen.get_node("%StoryStrip").visible, "%s: no story strip" % label)
	assert_true(not screen.get_node("%ChoiceCard").visible, "%s: no choice card" % label)


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
