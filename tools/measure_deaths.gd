## Measures how hard chapter 1 is to survive, for tuning the death rates (issue #303): the
## scripted play of tools/scripted_play.gd on seeds 0–49 for 40 turns. Prints how many
## species die out, how many crash (lose at least half their population in one turn after
## turn 5), how many fall to half their peak or less after turn 5, the share of the deaths
## not of age that events cause, and the main cause of death in the turn each died out.
##   ./scripts/godot.sh --headless --path . --script res://tools/measure_deaths.gd
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SEEDS := 50
const TURNS := 40
const CRASH_AFTER_TURN := 5


func _initialize() -> void:
	print(measure())
	quit()


## The numbers of the measurement, as one line.
static func measure() -> String:
	var died_out := 0
	var crashed := 0
	var event_deaths := 0
	var other_deaths := 0
	var from_peak := 0
	var last_causes := {}
	for world_seed: int in SEEDS:
		var game := GameState.new_game(world_seed, true)
		var has_crashed := false
		var fell_from_peak := false
		var peak := 0
		for turn: int in TURNS:
			var before := _total(game.populations)
			peak = maxi(peak, before)
			ScriptedPlay.play_turn(game)
			var after := _total(game.populations)
			if turn + 1 > CRASH_AFTER_TURN and after * 2 <= before:
				has_crashed = true
			if turn + 1 > CRASH_AFTER_TURN and after * 2 <= peak:
				fell_from_peak = true
			var by_cause := {}
			for counted: Dictionary in game.last_deaths.values():
				for cause: String in counted:
					by_cause[cause] = by_cause.get(cause, 0) + counted[cause]
					if cause == GameState.DEATH_EVENTS:
						event_deaths += counted[cause]
					elif cause != GameState.DEATH_AGE:
						other_deaths += counted[cause]
			if game.populations.is_empty():
				died_out += 1
				by_cause.erase(GameState.DEATH_AGE)
				var worst: String = "none"
				for cause: String in by_cause:
					if worst == "none" or by_cause[cause] > by_cause[worst]:
						worst = cause
				last_causes[worst] = last_causes.get(worst, 0) + 1
				break
		if has_crashed:
			crashed += 1
		if fell_from_peak:
			from_peak += 1
	var share := event_deaths * 100.0 / maxi(event_deaths + other_deaths, 1)
	return (
		(
			"died out %d/%d, crashed %d/%d, events %.0f%% of deaths not of age (%d of %d);"
			+ " half below peak %d/%d, died out of %s"
		)
		% [
			died_out,
			SEEDS,
			crashed,
			SEEDS,
			share,
			event_deaths,
			event_deaths + other_deaths,
			from_peak,
			SEEDS,
			last_causes,
		]
	)


static func _total(populations: Dictionary) -> int:
	var total := 0
	for size: int in populations.values():
		total += size
	return total
