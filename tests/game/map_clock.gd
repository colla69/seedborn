## Runs the map screen's clock in tests, in place of the skip button it replaced.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Mutation := preload("res://src/game/mutation.gd")

## A hair more than a skip's seconds, so float rounding never leaves its last step undone.
const SLACK := 1.0001


## Passes the real seconds of one whole skip at the clock's speed and pace. A choice that
## waits is first settled, see settle_choices(). The intro, which holds the clock, stops it,
## as on the phone.
static func run_skip(screen: Control) -> void:
	settle_choices(screen)
	screen.pass_time(step_seconds(screen) * GameState.SKIP_STEPS * SLACK)


## Runs a skip, then settles a choice the skip brought, whose card would hide the story.
static func run_skip_and_settle(screen: Control) -> void:
	run_skip(screen)
	settle_choices(screen)


## Settles every choice that waits, as a skip's start settles it: an event's choice is
## answered with Stay, a rival meeting and a mutation are let pass. A mutation can wait
## behind another choice, so this settles each in turn.
static func settle_choices(screen: Control) -> void:
	var game: RefCounted = screen.get("_game")
	while screen.get("_choice_waits"):
		if game.pending_choice != GameState.NO_CHOICE:
			screen.get_node("%StayButton").pressed.emit()
		elif game.mutation.waits(game):
			game.mutation.pending = Mutation.NONE
			screen.call("_show_choice")
		else:
			game.contact.pending = GameState.NO_RIVAL
			screen.call("_show_choice")


## The real seconds of one inner step on the screen's clock now.
static func step_seconds(screen: Control) -> float:
	var clock: RefCounted = screen.get("_clock")
	return clock.seconds_per_step()
