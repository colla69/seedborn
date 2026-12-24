extends RefCounted
## The two answers of the choice that waits on the map: a split's (follow the new line or
## the old), an event's (flee or stay), a rival's (fight or move away) or a mutation's (keep
## it or let it go), in that order. Plain
## code, so the map screen only draws the card.
##
##   var answers := ChoiceAnswers.buttons(game)
##   if not answers.is_empty():
##       title.text = ChoiceAnswers.card(game)["title"]
##       button.text = answers["first"]
##   ChoiceAnswers.first(game)  # on a tap of the first button

const Narration := preload("res://src/story/narration.gd")


## The texts of both buttons and whether each can be pressed: {"first": String,
## "first_on": bool, "second": String, "second_on": bool, "first_is_action": bool}, the
## last true when the first answer is the card's main action, keeping a mutation. Empty
## when no choice waits.
## A rival's choice waits only while one of its answers can be given: a move or spread
## before it can take that away.
static func buttons(game: RefCounted) -> Dictionary:
	if game.split.waits():
		return {
			"first": "Follow the %s" % game.split.new_name(game),
			"first_on": true,
			"second": "Follow the %s" % game.split.old_name(game),
			"second_on": true,
			"first_is_action": false,
		}
	var event_waits: bool = game.pending_choice != game.NO_CHOICE
	var can_fight: bool = game.contact.can_fight(game)
	var can_move_away: bool = game.contact.can_move_away(game)
	if not (event_waits or can_fight or can_move_away):
		if game.mutation.waits(game):
			var trait_name := _trait_name(game)
			return {
				"first": "Keep %s" % trait_name,
				"first_on": true,
				"second": "Let %s go" % trait_name,
				"second_on": true,
				"first_is_action": true,
			}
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
			"first_is_action": false,
		}
	var can_flee: bool = game.can_flee()
	var flee: String = beat["flee"]
	var refuges: Array[int] = game.flight_refuges(game.events[game.pending_choice])
	if can_flee and refuges.size() == 1:
		flee = "Flee to the %s" % _region_name(game, refuges[0])
	return {
		"first": flee if can_flee else beat["no_flee"],
		"first_on": can_flee,
		"second": beat["stay"],
		"second_on": true,
		"first_is_action": false,
	}


## What the waiting choice is about, for the card above its buttons: {"title": String,
## "line": String}, the line "" when there is nothing short to add. Empty when no choice
## waits. Never the story's passage, which stays on the story strip.
static func card(game: RefCounted) -> Dictionary:
	if buttons(game).is_empty():
		return {}
	if game.split.waits():
		return {"title": game.split.CARD_TITLE, "line": ""}
	if game.pending_choice != game.NO_CHOICE:
		var event: Dictionary = game.events[game.pending_choice]
		var kind: Dictionary = game.event_types[event["event_id"]]
		var lived: Array = event["regions"].filter(
			func(id: int) -> bool: return game.populations.has(id)
		)
		var where: int = lived[0] if not lived.is_empty() else event["regions"][0]
		return {
			"title": "%s in the %s" % [kind["name"], _region_name(game, where)],
			"line": kind.get("description", ""),
		}
	if game.mutation.waits(game):
		return {
			"title": "A few young were born with %s" % _trait_name(game),
			"line": ("%s It may not last." % _trait_description(game)).strip_edges(),
		}
	return {"title": "%s at the border" % game.rivals[game.contact.pending]["name"], "line": ""}


## The first answer of the waiting choice: follow the new line, flee an event, keep a
## mutation, or fight a rival.
static func first(game: RefCounted) -> bool:
	if game.split.waits():
		return game.split.follow_new(game)
	if game.pending_choice != game.NO_CHOICE:
		return game.flee()
	if game.mutation.waits(game):
		return game.mutation.keep(game)
	return game.contact.fight(game)


## The second answer of the waiting choice: follow the old line, stay for an event, let a
## mutation go, or move away from a rival.
static func second(game: RefCounted) -> bool:
	if game.split.waits():
		return game.split.follow_old(game)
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


## On the three trees the mutation is an answer of the three trees, not of the old tree.
static func _trait_name(game: RefCounted) -> String:
	if game.three != null:
		return game.three.name_of(game.mutation.pending)
	return game.tree_index.entry(game.tree, game.mutation.pending)["name"]


## The answers of the three trees have no description, so the line there is only the
## warning that it may not last.
static func _trait_description(game: RefCounted) -> String:
	if game.three != null:
		return ""
	return game.tree_index.entry(game.tree, game.mutation.pending)["description"]


static func _region_name(game: RefCounted, region_id: int) -> String:
	return game.biome_name(game.region_map.regions[region_id]["biome"])
