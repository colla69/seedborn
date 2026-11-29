## Every screen, on many seeds, as a phone shows it: nothing reaches past the screen,
## nothing needs a sideways scroll, every button is big enough to tap. A new screen gets
## a test here.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MainScene := preload("res://src/main.tscn")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TurnHint := preload("res://src/game/turn_hint.gd")

const SEEDS := 20


func test_the_debug_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var mild := seed_value % 2 == 0
		await _expect_fit(
			MainScene,
			func(screen: Control) -> void: screen.start_with(seed_value, mild),
			"seed %d" % seed_value
		)


func test_the_map_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			MapScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value
		)


## After a turn the survival line, the news and a hint all show at once.
func test_the_map_screen_with_a_hint_fits_a_phone() -> void:
	var hinted := 0
	# Seed 42 has an announced event after its first turn, so a hint shows.
	for seed_value: int in range(SEEDS) + [42]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		screen.get_node("%EndTurnButton").pressed.emit()
		await Phone.lay_out()
		var news: Label = screen.get_node("%EventNews")
		var label := "seed %d" % seed_value
		assert_true(screen.get_node("%Survival").visible, label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		if news.visible and not TurnHint.text(game).is_empty():
			hinted += 1
		phone.free()
	assert_true(hinted > 0, "no seed showed a hint")


## For every region, the action menu opened on it lies on the screen and beside the field.
func test_the_action_menu_fits_a_phone_on_every_region() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		var menu: Control = screen.get_node("%ActionMenu")
		for target: int in game.region_map.regions.size():
			var source: int = game.region_map.regions[target]["neighbors"][0]
			game.populations = {source: 10}
			board.region_tapped.emit(source)
			board.region_tapped.emit(target)
			var label := "seed %d, region %d" % [seed_value, target]
			var field: Rect2 = board.hex_rect(target)
			field.position += board.global_position
			assert_true(menu.visible, label)
			assert_true(
				not menu.get_global_rect().intersects(field),
				"%s: the menu %s covers its field %s" % [label, menu.get_global_rect(), field]
			)
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
			# Tapping the selected region again clears the selection for the next one.
			board.region_tapped.emit(source)
		phone.free()


func test_the_tree_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value
		)


func _expect_fit(scene: PackedScene, setup: Callable, label: String) -> void:
	var phone := Phone.open(scene, setup)
	await Phone.lay_out()
	var found := Phone.problems(phone)
	# The first few are enough to see what is wrong.
	assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
	phone.free()
