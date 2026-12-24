## The flight from the event of the waiting choice: each population in a region the event
## hits moves, as GameState.move() does but at no cost, into its neighbour with the best fit
## that the event does not hit, as refuge_from() picks it, and what does not fit there
## into the next one. The player's flight and the instinct's flight from a kind of event it
## remembers move alike and differ in what the history and the book say. It lives beside
## GameState and not in it, since GameState is at its limit of lines.
##
##   if game.can_flee():
##       Flight.flee(game)  # the player's answer
##       Flight.flee_by_instinct(game)  # the answer of InstinctMemory
extends RefCounted

const EventCatalog := preload("res://src/world/event_catalog.gd")
const Niche := preload("res://src/game/niche.gd")

## The choices the narration notes for a flight by instinct, as data/book.json names them:
## into land of another name, and into land of the name they left, as "flee_nearby".
const REMEMBERED := "flee_memory"
const REMEMBERED_NEARBY := "flee_memory_nearby"


## The player's flight. Returns false and changes nothing when game.can_flee() says no.
static func flee(game: RefCounted) -> bool:
	if not game.can_flee():
		return false
	var event: Dictionary = game.events[game.pending_choice]
	var log_each := func(refuge: int, moved: int) -> void:
		var text := (
			"Fled the %s to %s: %s went"
			% [game._event_name(event), game._region_names[refuge], game.grouped(moved)]
		)
		game._log(game.HISTORY_ACTION, text, refuge)
	var flight := _move_out(game, event, log_each)
	# The book names the refuge most of them reached: without it, a flight followed by a
	# line on the region they left reads as a walk back into danger. A refuge with the name
	# of the land they left would read as a flight into the event, so that one goes unnamed.
	var slots := _slots(game, event, flight)
	var refuge: int = flight["refuge"]
	if game._region_names[refuge] == game._region_names[flight["source"]]:
		game.narration.note_choice(game, "flee_nearby", slots)
	else:
		slots["region"] = game._region_names[refuge]
		game.narration.note_choice(game, "flee", slots, {"to": refuge})
	_close(game, flight)
	return true


## The instinct's flight from a kind of event it lived through: one history entry for the
## whole flight, and the narration's REMEMBERED choice. Returns false and changes nothing
## when game.can_flee() says no.
static func flee_by_instinct(game: RefCounted) -> bool:
	if not game.can_flee():
		return false
	var event: Dictionary = game.events[game.pending_choice]
	var flight := _move_out(game, event, func(_refuge: int, _moved: int) -> void: pass)
	var refuge: int = flight["refuge"]
	var text := (
		"Fled the %s by instinct: %s went"
		% [game._event_name(event), game.grouped(flight["moved"])]
	)
	game._log(game.HISTORY_ACTION, text, refuge)
	var slots := _slots(game, event, flight)
	# As flee() does, a refuge with the name of the land they left goes unnamed.
	if game._region_names[refuge] == game._region_names[flight["source"]]:
		game.narration.note_choice(game, REMEMBERED_NEARBY, slots)
	else:
		slots["region"] = game._region_names[refuge]
		game.narration.note_choice(game, REMEMBERED, slots, {"to": refuge})
	_close(game, flight)
	return true


## Moves every population out of the event's path and calls on_move with each refuge and
## how many went there. Returns {"refuge": the refuge most of them reached, "source": the
## land they came from, "moved": how many went in all, "left": the names of the lands they
## left, such as "the Plains"}.
static func _move_out(game: RefCounted, event: Dictionary, on_move: Callable) -> Dictionary:
	var flight := {"refuge": game.NO_REGION, "source": game.NO_REGION, "moved": 0, "left": []}
	var most_moved := -1
	for region_id: int in event["regions"]:
		if game.populations.has(region_id):
			flight["left"].append("the %s" % game._region_names[region_id])
		# A refuge that fills up sends the rest on to the next one, so only those for whom
		# no neighbour has room stay in the path.
		while game.populations.has(region_id) and game._refuge(region_id, event) != game.NO_REGION:
			var refuge: int = game._refuge(region_id, event)
			var moved: int = game._relocate(region_id, refuge)
			on_move.call(refuge, moved)
			flight["moved"] += moved
			if moved > most_moved:
				flight["refuge"] = refuge
				flight["source"] = region_id
				most_moved = moved
	return flight


## "where" is the land they left, which the book counts as left, as after a gone beat.
static func _slots(game: RefCounted, event: Dictionary, flight: Dictionary) -> Dictionary:
	return {
		"event": game._event_name(event).to_lower(),
		"where": "the %s" % game._region_names[flight["source"]]
	}


static func _close(game: RefCounted, flight: Dictionary) -> void:
	# Every land they fled counts as left, though "where" names only one.
	for where: String in flight["left"]:
		game.narration.note_left(where)
	game.choices[game.pending_choice] = game.FLED
	game.pending_choice = game.NO_CHOICE
	game.story.after_action(game)


## The refuges a flight from the event would fill, each once, in the order flee() fills
## them, and NO_REGION last when some would find no room. Changes nothing.
static func refuges(game: RefCounted, event: Dictionary) -> Array[int]:
	var found: Array[int] = []
	var sizes: Dictionary = game.populations.duplicate()
	for region_id: int in event["regions"]:
		while sizes.get(region_id, 0) > 0:
			var refuge: int = refuge_from(game, sizes, region_id, event)
			if not found.has(refuge):
				found.append(refuge)
			if refuge == game.NO_REGION:
				return found
			var moving := mini(sizes[region_id], game.cap(refuge) - sizes.get(refuge, 0))
			sizes[refuge] = sizes.get(refuge, 0) + moving
			sizes[region_id] -= moving
	return found


## The neighbour of region_id, with these sizes, region id → population, that is open, that
## has room and that neither the event nor another regional event hits from now until the
## event ends, or NO_REGION when there is none: a flight never runs into another event.
## Land the species can live in comes first, then the best fit, then the lowest id.
static func refuge_from(
	game: RefCounted, sizes: Dictionary, region_id: int, event: Dictionary
) -> int:
	var struck := {}
	for other: Dictionary in game.events:
		# The choice opens before the event starts, so what strikes later counts too.
		if other["end_turn"] < game.turn or other["start_turn"] > event["end_turn"]:
			continue
		# A global event strikes every neighbor alike, so it cannot set one apart.
		if game.event_types[other["event_id"]]["scope"] == EventCatalog.GLOBAL:
			continue
		for id: int in other["regions"]:
			struck[id] = true
	var best: int = game.NO_REGION
	var best_rank := Vector3i.ZERO
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		if event["regions"].has(neighbor) or struck.has(neighbor) or not game.is_open(neighbor):
			continue
		if Niche.competitor_at(game, neighbor) or sizes.get(neighbor, 0) >= game.cap(neighbor):
			continue
		var rank := Vector3i(1 if game.lives_in(neighbor) else 0, game.fit(neighbor), -neighbor)
		if best == game.NO_REGION or rank > best_rank:
			best = neighbor
			best_rank = rank
	return best
