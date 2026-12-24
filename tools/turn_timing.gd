## Prints the time of a new game and the mean time of one game turn on seed 42, headless.
##
##   ./scripts/godot.sh --headless --path . --script res://tools/turn_timing.gd
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const TURNS := 20


func _init() -> void:
	_time(false, "")
	_time(true, " (three trees)")
	quit()


func _time(three_trees: bool, label: String) -> void:
	var started := Time.get_ticks_usec()
	var game: RefCounted = GameState.new_game(42, true, three_trees)
	var made := Time.get_ticks_usec()
	for turn: int in TURNS:
		ScriptedPlay.play_turn(game)
	var ended := Time.get_ticks_usec()
	var new_game_ms := (made - started) / 1000.0
	var turn_ms := (ended - made) / 1000.0 / TURNS
	print("new game%s: %.0f ms, one turn: %.1f ms" % [label, new_game_ms, turn_ms])
