extends RefCounted
## The two answers of the choice that waits on the map: an event's (flee or stay), a
## rival's (fight or move away) or a mutation's (keep it or let it go), in that order. Plain
## code, so the map screen only draws the buttons.
##
##   var answers := ChoiceAnswers.buttons(game)
##   if not answers.is_empty():
##       button.text = answers["first"]
##   ChoiceAnswers.first(game)  # on a tap of the first button

const Narration := preload("res://src/story/narration.gd")


## The texts of both buttons and whether each can be pressed: {"first": String,
## "first_on": bool, "second": String, "second_on": bool}. Empty when no choice waits.
## A rival's choice waits only while one of its answers can be given: a move or spread
## before it can take that away.
static func buttons(game: RefCounted) -> Dictionary:
	var event_waits: bool = game.pending_choice != game.NO_CHOICE
	var can_fight: bool = game.contact.can_fight(game)
	var can_move_away: bool = game.contact.can_move_away(game)
	if not (event_waits or can_fight or can_move_away):
		if game.mutation.waits(game):
			return {"first": "Keep it", "first_on": true, "second": "Let it go", "second_on": true}
		return {}
	var beat := choice_beat(game)
	if beat.is_empty():
		return {}
	if not event_waits:
		return {
			"first": beat["fight"] if can_fight else beat["no_fight"],
			"first_on": can_fight,
			"second": beat["move_away"] if can_move_away else beat["no_move_away"],
			"second_on": can_move_away,
		}
	var can_flee: bool = game.can_flee()
	return {
		"first": beat["flee"] if can_flee else beat["no_flee"],
		"first_on": can_flee,
		"second": beat["stay"],
		"second_on": true,
	}


## The first answer of the waiting choice: flee an event, keep a mutation, or fight a rival.
static func first(game: RefCounted) -> bool:
	if game.pending_choice != game.NO_CHOICE:
		return game.flee()
	if game.mutation.waits(game):
		return game.mutation.keep(game)
	return game.contact.fight(game)


## The second answer of the waiting choice: stay for an event, let a mutation go, or move
## away from a rival.
static func second(game: RefCounted) -> bool:
	if game.pending_choice != game.NO_CHOICE:
		return game.stay()
	if game.mutation.waits(game):
		return game.mutation.let_go(game)
	return game.contact.move_away(game)


## The beat of the last story that hands the player the waiting choice, or empty.
static func choice_beat(game: RefCounted) -> Dictionary:
	for beat: Dictionary in game.last_story:
		if beat["fact"] == Narration.CHOICE_FACT and beat["subject"] == game.pending_choice:
			return beat
		var rival: int = game.contact.pending
		if beat["fact"] == Narration.RIVAL_CHOICE_FACT and beat["subject"] == rival:
			return beat
	return {}
