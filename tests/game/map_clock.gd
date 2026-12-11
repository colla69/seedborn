## Runs the map screen's clock in tests, in place of the skip button it replaced.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Mutation := preload("res://src/game/mutation.gd")

## A hair more than a skip's seconds, so float rounding never leaves its last step undone.
const SLACK := 1.0001


## Passes the real seconds of one whole skip at the clock's speed and pace. A choice that
## waits is first settled as a skip's start settles it: an event's choice is answered with
## Stay, a rival meeting and a mutation are let pass. A panel that holds the clock stops it,
## as on the phone. A mutation can wait behind another choice, so this settles each in turn.
static func run_skip(screen: Control) -> void:
	var game: RefCounted = screen.get("_game")
	while screen.get_node("%ChoiceButtons").visible:
		if game.pending_choice != GameState.NO_CHOICE:
			screen.get_node("%StayButton").pressed.emit()
		elif game.mutation.waits(game):
			game.mutation.pending = Mutation.NONE
			screen.call("_show_choice")
		else:
			game.contact.pending = GameState.NO_RIVAL
			screen.call("_show_choice")
	screen.pass_time(step_seconds(screen) * GameState.SKIP_STEPS * SLACK)


## The real seconds of one inner step on the screen's clock now.
static func step_seconds(screen: Control) -> float:
	var clock: RefCounted = screen.get("_clock")
	return clock.seconds_per_step()
