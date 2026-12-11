## The facts of the narrator's lines about a planet event, each true or false for one
## event, an index in game.events. narration.gd asks them through holds(). They live beside
## narration.gd and not in it, since narration.gd is at its limit of lines. Plain data, no
## nodes.
##
##   EventFacts.holds("event_struck", game, event_index, announce_turns)
extends RefCounted

const EventCatalog := preload("res://src/world/event_catalog.gd")


## announce_turns is the game's ANNOUNCE_TURNS: an event is announced that many turns
## before it strikes.
static func holds(fact: String, game: RefCounted, subject: int, announce_turns: int) -> bool:
	match fact:
		"event_announced":
			return _is_coming(game, subject) and _is_announced(game, subject, announce_turns)
		"event_coming":
			return _is_coming(game, subject)
		"event_struck":
			return game.events[subject]["start_turn"] <= game.turn
		"event_survived":
			return _is_over(game, subject) and _holds_any(game, game.events[subject]["regions"])
		"event_over":
			return _is_over(game, subject)
	return _holds_answer_fact(fact, game, subject)


static func is_global(game: RefCounted, event: Dictionary) -> bool:
	return game.event_types[event["event_id"]]["scope"] == EventCatalog.GLOBAL


## The facts that follow the player's answer to the event's choice. The stay lines say
## they are in the event's path, so they hold only while some of them still are: a
## species that stayed and then moved away, or died, gets the plain event lines. The fled
## lines say they are out of it, so a species that fled and went back gets them too.
static func _holds_answer_fact(fact: String, game: RefCounted, subject: int) -> bool:
	var in_path := _holds_any(game, game.events[subject]["regions"])
	var fled := _answered(game, subject, game.FLED) and not in_path
	var stayed := _answered(game, subject, game.STAYED) and in_path
	match fact:
		"event_fled":
			return _is_coming(game, subject) and fled
		"event_stayed":
			return _is_coming(game, subject) and stayed
		"event_struck_fled":
			return not _is_coming(game, subject) and fled
		"event_struck_stayed":
			return not _is_coming(game, subject) and stayed
		"event_over_fled":
			return _is_over(game, subject) and fled
		"event_over_returned":
			return _is_over(game, subject) and _answered(game, subject, game.FLED) and in_path
	push_error("threads.json names an unknown fact: %s" % fact)
	return false


static func _is_coming(game: RefCounted, event_index: int) -> bool:
	return game.turn < game.events[event_index]["start_turn"]


static func _answered(game: RefCounted, event_index: int, answer: String) -> bool:
	return game.choices.get(event_index, "") == answer


static func _is_over(game: RefCounted, event_index: int) -> bool:
	return game.events[event_index]["end_turn"] < game.turn


## Announced, and it hits the whole planet or a region the species holds.
static func _is_announced(game: RefCounted, event_index: int, announce_turns: int) -> bool:
	var event: Dictionary = game.events[event_index]
	if event["start_turn"] > game.turn + announce_turns:
		return false
	return is_global(game, event) or _holds_any(game, event["regions"])


static func _holds_any(game: RefCounted, region_ids: Array) -> bool:
	return region_ids.any(func(id: int) -> bool: return game.populations.has(id))
