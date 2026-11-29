## Every screen, on many seeds, as a phone shows it: nothing reaches past the screen,
## nothing needs a sideways scroll, every button is big enough to tap. A new screen gets
## a test here.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MainScene := preload("res://src/main.tscn")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")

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
