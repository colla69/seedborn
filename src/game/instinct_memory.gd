## The memory of the species or of a rival, from "Instinct: the species moves by itself" in
## research/concept.md: the kinds of event it lived through, which its instinct flees by
## itself when one is announced again, and the owners it lost a fight to, whose land the
## instinct keeps away from. Fully determined by the state, so it draws nothing.
##
##   game.memory.note_skip_start(game)  # in GameState.start_skip()
##   game.memory.note_skip_end(game)  # in GameState.finish_skip(), before the turn ends
##   InstinctMemory.answer(game, announced)  # once the choice of the announced events opens
##   InstinctMemory.kept_away(game)  # the hexes the instinct never claims or moves into
##
## A rival's memory lives as plain data in game.rivals[index]["memory"], see
## RivalTurn.memory_of(), so two games with the same seed and actions stay equal.
extends RefCounted

const Flight := preload("res://src/game/flight.gd")
## The instinct never claims or moves into a hex within this many hex steps of a hex held by
## an owner it lost a fight to.
const AVOID_REACH := 2
## The owner of game.populations, in rivals and owner; a rival is its index in game.rivals.
const SPECIES := -1

## Event id, the "id" in data/events.json → true, for each kind of event the owner lived
## through.
var events: Dictionary = {}
## Owner → true, for each owner this one lost a fight to: a rival index, or SPECIES.
var rivals: Dictionary = {}
## Whose memory this is: SPECIES or a rival index.
var owner: int = SPECIES
## Index in game.events → true, for each event that started while the owner held a hex in
## its path, until the event ends.
var _struck: Dictionary = {}


## Keeps the memory in data, a rival's Dictionary, and reads what data holds already.
func keep_in(data: Dictionary) -> void:
	data.merge({"events": {}, "rivals": {}, "struck": {}})
	events = data["events"]
	rivals = data["rivals"]
	_struck = data["struck"]


## Notes the events that start on this skip with the owner in their path.
func note_skip_start(game: RefCounted) -> void:
	for index: int in game.events.size():
		var event: Dictionary = game.events[index]
		if event["start_turn"] == game.turn and _holds_any(game, event["regions"]):
			_struck[index] = true


## Remembers the kind of each noted event that ends on this skip, when some of the owner
## are still alive, once however many hexes it hit.
func note_skip_end(game: RefCounted) -> void:
	for index: int in _struck.keys():
		var event: Dictionary = game.events[index]
		if event["end_turn"] != game.turn:
			continue
		_struck.erase(index)
		if not held(game).is_empty():
			events[event["event_id"]] = true


## Call when the owner loses a fight to the other owner, as attacker or as defender.
func note_loss(other: int) -> void:
	rivals[other] = true


## The owner's populations, hex id → size.
func held(game: RefCounted) -> Dictionary:
	return populations_of(game, owner)


## Hex id → true for each hex within AVOID_REACH hex steps of a hex held by an owner this
## one lost a fight to, those hexes too.
func avoided(game: RefCounted) -> Dictionary:
	var found := {}
	var frontier: Array[int] = []
	for other: int in rivals:
		for region_id: int in populations_of(game, other):
			if not found.has(region_id):
				found[region_id] = true
				frontier.append(region_id)
	for _step: int in AVOID_REACH:
		var next: Array[int] = []
		for region_id: int in frontier:
			for neighbour: int in game.region_map.regions[region_id]["neighbors"]:
				if not found.has(neighbour):
					found[neighbour] = true
					next.append(neighbour)
		frontier = next
	return found


## Answers the waiting choice with Flight.flee_by_instinct() while its event is of a kind
## the species remembers and the flight leaves nobody behind, and opens the choice of the
## next of the announced events after each. A choice it cannot flee stays for the player.
## When no choice waits after a flight, a rival's meeting, which the event's choice held
## back, opens and is told at once.
static func answer(game: RefCounted, announced: Array) -> void:
	var fled := false
	while game.pending_choice != game.NO_CHOICE and game.can_flee():
		var event: Dictionary = game.events[game.pending_choice]
		if not game.memory.events.has(event["event_id"]):
			break
		Flight.flee_by_instinct(game)
		fled = true
		game._open_choice(announced.slice(announced.find(event) + 1))
	if fled and game.pending_choice == game.NO_CHOICE:
		game.contact.open(game)
		game.story.after_action(game)


## The hexes the species' instinct keeps away from: avoided() of game.memory.
static func kept_away(game: RefCounted) -> Dictionary:
	return game.memory.avoided(game)


## The populations of the owner: game.populations for SPECIES, else the rival's.
static func populations_of(game: RefCounted, of_owner: int) -> Dictionary:
	if of_owner == SPECIES:
		return game.populations
	return game.rivals[of_owner]["populations"]


func _holds_any(game: RefCounted, region_ids: Array) -> bool:
	var populations := held(game)
	return region_ids.any(func(id: int) -> bool: return populations.has(id))
