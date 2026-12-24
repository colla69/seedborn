## Prints the time of a new game and the mean time of one game turn on seed 42, headless,
## also on the three trees with fly_far held everywhere, the widest flight over water.
##
##   ./scripts/godot.sh --headless --path . --script res://tools/turn_timing.gd
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const TURNS := 20


## A growth whose held traits also give fly_far in every biome.
class FarWings:
	extends "res://src/evolution/tree_growth.gd"

	func _init(paths: Dictionary, dials: Dictionary) -> void:
		super(paths, dials)

	func abilities(biome: String) -> Array[String]:
		var held: Array[String] = super(biome)
		held.append("fly_far")
		return held


func _init() -> void:
	_time(false, false, "")
	_time(true, false, " (three trees)")
	_time(true, true, " (three trees, fly_far)")
	quit()


func _time(three_trees: bool, far_wings: bool, label: String) -> void:
	var started := Time.get_ticks_usec()
	var game: RefCounted = GameState.new_game(42, true, three_trees)
	if far_wings:
		game.three.growth = FarWings.new(game.three.growth._paths, game.three.growth._dials)
	var made := Time.get_ticks_usec()
	for turn: int in TURNS:
		ScriptedPlay.play_turn(game)
	var ended := Time.get_ticks_usec()
	var new_game_ms := (made - started) / 1000.0
	var turn_ms := (ended - made) / 1000.0 / TURNS
	print("new game%s: %.0f ms, one turn: %.1f ms" % [label, new_game_ms, turn_ms])
