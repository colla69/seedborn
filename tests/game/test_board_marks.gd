extends "res://tests/test_case.gd"

const BoardMarks := preload("res://src/game/board_marks.gd")
const GameState := preload("res://src/game/game_state.gd")


func test_weather_lists_a_striking_event_then_an_announced_one() -> void:
	var game: RefCounted = GameState.new_game(42, false)
	game.turn = 4
	game.events = [
		{"event_id": "drought", "start_turn": 6, "end_turn": 7, "regions": [2, 3]},
		{"event_id": "quake", "start_turn": 3, "end_turn": 5, "regions": [1]},
		{"event_id": "quake", "start_turn": 9, "end_turn": 9, "regions": [4]},
	]
	var weather: Array[Dictionary] = BoardMarks.weather(game)
	assert_eq(weather.size(), 2, "the event past the announce turns waits")
	assert_eq(
		weather[0],
		{
			"key": "quake@3",
			"event_id": "quake",
			"regions": [1],
			"global": false,
			"striking": true,
		},
		"the striking event"
	)
	assert_eq(
		weather[1],
		{
			"key": "drought@6",
			"event_id": "drought",
			"regions": [2, 3],
			"global": false,
			"striking": false,
		},
		"the announced event"
	)


func test_weather_marks_a_global_event() -> void:
	var game: RefCounted = GameState.new_game(42, false)
	game.turn = 2
	game.events = [{"event_id": "ice_age", "start_turn": 2, "end_turn": 4, "regions": [0, 1]}]
	var weather: Array[Dictionary] = BoardMarks.weather(game)
	assert_eq(weather.size(), 1)
	assert_true(weather[0]["global"], "global")
	assert_true(weather[0]["striking"], "striking")
	assert_eq(weather[0]["key"], "ice_age@2")
