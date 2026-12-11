## When the story tells a passage: after a moment, and now and then. The game calls
## after_step() after each inner step and after_action() after each action of the player.
## A choice that has just opened is told at once, since the player must read it. A moment
## is told at an inner step, once
## game.STORY_GATHER_YEARS have passed since the last passage, together with the moments
## that came meanwhile. With no moment for game.QUIET_STORY_YEARS, a quiet passage comes
## from the open threads. Only game years and the game's state decide, so every speed and
## frame rate tells the same story. Plain data, no nodes.
##
##   game.story.after_action(game)
extends RefCounted

## A passage was told, at its moment: the game holds the state it was told from.
signal told(passage: Array[Dictionary])

const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")

## The game years of one inner step and of one skip, as SKIP_YEARS / SKIP_STEPS and
## SKIP_YEARS in game_state.gd; test_story_timing.gd holds them equal.
const STEP_YEARS := 250
## With no moment for this many game years, a quiet passage comes from the open threads.
const QUIET_STORY_YEARS := 1000
## Moments within this many game years of the last passage wait and are told together, in
## one passage, not as a stack of passages. Three inner steps, so a passage has enough to say.
const STORY_GATHER_YEARS := 3 * STEP_YEARS

## Game years passed since the game began: STEP_YEARS for each inner step.
var years: int = 0

## How many passages have been told, so a screen can tell a new one from the last.
var count: int = 0
## Region id → births, and region id → {cause: deaths}, since the last passage, for the
## narrator's facts on the numbers.
var births: Dictionary = {}
var deaths: Dictionary = {}
## Whether a moment came since the last passage: a history entry other than an action or
## points. A new fight counts too.
var moment := false
## years at the last passage.
var _year: int = 0
## The size of game.contact.fights at the last passage.
var _fights: int = 0
## The event's and the rival's choice the passages told last, so a choice that opens is
## told at once, and once. -1 is none, as NO_CHOICE and NO_RIVAL in game_state.gd.
var _event_choice: int = -1
var _rival_choice: int = -1


## Call after each inner step of a skip.
func after_step(game: RefCounted, step: int) -> void:
	years += STEP_YEARS
	# The last step's moments are told after finish_skip(), with the events it starts.
	if step < game.SKIP_STEPS - 1:
		check(game, game.turn)


## Call after each action of the player. Only a choice the action opened is told at once.
## The action's moment waits for the next inner step: told at the tap, it came before any
## years had passed and said nothing of the action, as on seed 5.
func after_action(game: RefCounted) -> void:
	if _has_untold_choice(game):
		check(game, game.turn)


## Tells a passage when one is due. story_turn is the turn the book files it under: the
## skip it belongs to.
func check(game: RefCounted, story_turn: int) -> void:
	# After the end, a tell is empty and would wipe the end passage from last_story.
	if game.narration.has_ended():
		return
	var since: int = years - _year
	var any_moment: bool = moment or game.contact.fights.size() > _fights
	# The end is told at once: no later step may come to tell it, and the book needs it.
	var is_end: bool = game.populations.is_empty()
	if is_end or _has_untold_choice(game) or (any_moment and since >= STORY_GATHER_YEARS):
		_told(game, game.narration.tell_moment(game, story_turn))
	elif since >= QUIET_STORY_YEARS:
		tell(game, story_turn)


## Tells a quiet passage: a short one goes on with the open threads.
func tell(game: RefCounted, story_turn: int) -> void:
	_told(game, game.narration.tell(game, story_turn))


func _told(game: RefCounted, passage: Array[Dictionary]) -> void:
	game.last_story = passage
	count += 1
	# Before the counts since the last passage reset, so a listener sees what it was told from.
	told.emit(game.last_story)
	_year = years
	moment = false
	_fights = game.contact.fights.size()
	births = {}
	deaths = {}
	# The narrator tells the event's choice first, and the rival's only once none waits.
	_event_choice = game.pending_choice
	if game.pending_choice == game.NO_CHOICE:
		_rival_choice = game.contact.pending


## The passages told for the skip that ended, oldest first, each its beats in order: those
## after the player's actions before it, during it and at its end. Before the first skip,
## the opening passage.
func last_turn_passages(game: RefCounted) -> Array[Array]:
	var turn: int = maxi(game.turn - 1, 1)
	var passages: Array[Array] = []
	var last := -1
	for entry: Dictionary in game.narration.record:
		if entry["kind"] != Narration.RECORD_BEAT or entry["turn"] != turn:
			continue
		# The opening, passage 0, is filed under the first turn, but told before it.
		if entry["passage"] == 0 and game.turn > 1:
			continue
		if entry["passage"] != last:
			passages.append([] as Array[Dictionary])
			last = entry["passage"]
		var as_told: Dictionary = entry.duplicate()
		as_told["text"] = entry.get(MomentPassage.TOLD, entry["text"])
		passages.back().append(as_told)
	return passages


## The fights with rivals since the last passage, oldest first, as contact.fights holds them.
func fights_since(game: RefCounted) -> Array[Dictionary]:
	return game.contact.fights.slice(_fights)


func count_births(region_id: int, born: int) -> void:
	births[region_id] = births.get(region_id, 0) + born


func count_deaths(region_id: int, cause: String, died: int) -> void:
	var counted: Dictionary = deaths.get(region_id, {})
	counted[cause] = counted.get(cause, 0) + died
	deaths[region_id] = counted


## The deaths of the cause since the last passage, in all regions.
func deaths_of(cause: String) -> int:
	var total := 0
	for counted: Dictionary in deaths.values():
		total += counted.get(cause, 0)
	return total


func _has_untold_choice(game: RefCounted) -> bool:
	return (
		(game.pending_choice != game.NO_CHOICE and game.pending_choice != _event_choice)
		or (game.contact.pending != game.NO_RIVAL and game.contact.pending != _rival_choice)
	)
