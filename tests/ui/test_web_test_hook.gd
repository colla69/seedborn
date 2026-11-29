extends "res://tests/test_case.gd"

const WebTestHook := preload("res://src/ui/web_test_hook.gd")
const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


func test_the_state_names_the_screen_and_its_visible_buttons() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var state := WebTestHook.state_of(Phone.screen_of(phone))
	assert_eq(state["screen"], "MapScreen")
	assert_true(state["buttons"].has("EvolveButton"), str(state["buttons"].keys()))
	var rect: Array = state["buttons"]["EvolveButton"]
	assert_true(rect[2] > 0 and rect[3] > 0, "has a size: %s" % [rect])
	phone.free()
