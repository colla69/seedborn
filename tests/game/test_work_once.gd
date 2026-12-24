## Guards the speed of the game by counting its work: a value is worked out again only when
## what it comes from has changed. Times differ between machines; these counts do not.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const Instinct := preload("res://src/game/instinct.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const WideWindow := preload("res://tests/game/wide_window.gd")

const SEED := 42
## A big species: the regions with which the owner saw the game slow down.
const HELD := 40
## Far more frames than a step of the clock has at 1×.
const FRAMES := 60


func test_a_turn_works_out_the_stats_of_each_set_of_traits_once() -> void:
	var game := _big_game()
	var before: int = game.sheets.built
	game.end_turn()
	var built: int = game.sheets.built - before
	# Each people's own traits, and the few sets a turn can turn them into.
	var most: int = (1 + game.rivals.size()) * 4
	assert_true(built <= most, "%d sheets built, at most %d" % [built, most])


func test_asking_again_for_the_same_traits_builds_no_sheet() -> void:
	var game := _big_game()
	var first: RefCounted = game.sheets.of(game, game.unlocked)
	var built: int = game.sheets.built
	assert_true(game.sheets.of(game, game.unlocked.duplicate()) == first, "the same sheet")
	for region_id: int in game.populations:
		game.fit(region_id)
	assert_eq(game.sheets.built, built)


func test_another_tree_gives_other_sheets() -> void:
	var game := _big_game()
	var first: RefCounted = game.sheets.of(game, game.unlocked)
	game.tree = game.tree.duplicate(true)
	assert_true(game.sheets.of(game, game.unlocked) != first, "the old tree's sheet")


func test_the_clock_works_out_each_next_population_once_a_step() -> void:
	var game := _big_game()
	var clock: RefCounted = GameClock.new(game)
	for _frame: int in FRAMES:
		for region_id: int in game.populations:
			clock.shown_population(region_id)
	assert_eq(clock.forecasts, game.populations.size())


func test_the_shown_population_follows_a_change_between_two_steps() -> void:
	var game := _big_game()
	var clock: RefCounted = GameClock.new(game)
	clock.advance(clock.seconds_per_step() * 0.5)
	for region_id: int in game.populations:
		clock.shown_population(region_id)
	var changed: int = game.populations.keys()[0]
	game.populations[changed] = roundi(game.populations[changed] * 0.5)
	var fresh: RefCounted = GameClock.new(game)
	fresh.restore(clock.saved())
	for region_id: int in game.populations:
		assert_eq(clock.shown_population(region_id), fresh.shown_population(region_id))


func test_a_walk_to_a_near_hex_does_not_cross_the_planet() -> void:
	var game := _big_game()
	var start: int = game.region_map.regions[0]["id"]
	var near: int = game.region_map.regions[start]["neighbors"][0]
	var asked: Array[int] = []
	var rule := func(id: int) -> bool:
		asked.append(id)
		return true
	var starts: Array[int] = [start]
	var found := Instinct.walk_to(game, starts, {near: true}, rule)
	assert_eq(found[near], Vector2i(1, start))
	assert_eq(asked.size(), game.region_map.regions[start]["neighbors"].size())


func test_a_remembered_rule_is_asked_once_per_hex() -> void:
	var asked: Array[int] = []
	var rule := Instinct.remembered(
		func(id: int) -> bool:
			asked.append(id)
			return id == 1
	)
	for _time: int in 3:
		assert_true(rule.call(1))
		assert_true(not rule.call(2))
	assert_eq(asked, [1, 2] as Array[int])


func test_a_closed_hint_page_is_never_filled() -> void:
	var screen := _open_map(_big_game())
	MapClock.run_skip(screen)
	assert_eq(screen.get("_hints").fills, 0)
	screen.free()


func test_an_open_hint_page_is_filled_again_only_for_a_change() -> void:
	var game := _big_game()
	var screen := _open_map(game)
	screen.get_node("%HintButton").pressed.emit()
	var hints: Control = screen.get("_hints")
	var fills: int = hints.fills
	assert_true(fills > 0, "an open page is filled")
	for _time: int in 3:
		hints.show_game(game)
	assert_eq(hints.fills, fills)
	screen.free()


func test_the_tree_fills_its_cards_again_only_for_a_change() -> void:
	var game := _big_game()
	game.evolution_points = 0
	var screen := _open_tree(game)
	var fills: int = screen.card_fills
	for _time: int in 3:
		screen.show_changes(0.0)
	assert_eq(screen.card_fills, fills, "nothing changed")
	game.evolution_points = 1000
	screen.show_changes(0.0)
	assert_eq(screen.card_fills, fills + 1, "every tier can be paid now")
	screen.free()


## A trait can need a biome the species lives in, and no trait opens while a split waits.
func test_new_land_and_a_waiting_split_fill_the_cards_again() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(SEED, true, false)
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var screen := _open_tree(game)
	var fills: int = screen.card_fills
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			game.populations[region["id"]] = GameState.MAX_POPULATION
			break
	screen.show_changes(0.0)
	assert_eq(screen.card_fills, fills + 1, "the species lives in a new biome")
	game.split.pending = {"trait": game.unlocked[0]}
	screen.show_changes(0.0)
	assert_eq(screen.card_fills, fills + 2, "a split waits")
	screen.free()


## What TreeFacts leaves out would stay old on an open tree.
func test_a_tree_left_open_shows_what_a_fresh_one_shows() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(SEED, true, false)
	var screen := _open_tree(game)
	for turn: int in 25:
		if turn % 5 == 0:
			_unlock_one(game)
		game.end_turn()
		screen.show_changes(0.0)
		var fresh := _open_tree(game)
		assert_eq(_cards(screen), _cards(fresh), "turn %d" % game.turn)
		fresh.free()
	screen.free()


func _big_game() -> GameState:
	# Old tree: goes with its code
	var plain := GameState.new_game(SEED, true, false)
	var game: GameState = OpenMap.all_open(plain)
	for region: Dictionary in game.region_map.regions:
		if game.populations.size() >= HELD:
			break
		if game.is_open(region["id"]):
			game.populations[region["id"]] = roundi(GameState.MAX_POPULATION * 0.5)
	assert_eq(game.populations.size(), HELD)
	return game


func _unlock_one(game: RefCounted) -> void:
	for entry: Dictionary in game.tree:
		if game.node_state(entry["id"]) == GameState.NodeState.CAN_UNLOCK:
			game.unlock(entry["id"])
			return


func _open_map(game: RefCounted) -> Control:
	return WideWindow.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))


func _open_tree(game: RefCounted) -> Control:
	return WideWindow.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))


## Trait id → what its card shows that the game can change.
func _cards(screen: Control) -> Dictionary:
	var shown := {}
	for entry: Dictionary in screen.get("_game").tree:
		var card: Control = screen.get_node("%Canvas").get_node(NodePath(String(entry["id"])))
		var marks: Array[bool] = []
		for mark: String in ["Ground", "Drift", "Strike"]:
			marks.append((card.get_node(mark) as Control).visible)
		var color: Color = card.get_theme_color("font_color")
		shown[entry["id"]] = [card.tie_texts(), marks, card.modulate, color]
	return shown
