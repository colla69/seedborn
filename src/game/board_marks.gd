## What a GameState puts on the map board as marks: the regions no trait opens yet, those a
## coming event warns, and the weather of the events. It lives beside the map screen and not
## in it, since the map screen is at its limit of lines.
##
##   board.show_closed(BoardMarks.closed_regions(game))
##   board.show_weather(BoardMarks.weather(game))
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")

## What the action menu and the info box say of land the species can get to but not live in.
const HARSH_TEXT := "They can get there, but not live there yet."


## The regions no unlocked trait opens yet.
static func closed_regions(game: RefCounted) -> Array[int]:
	var closed: Array[int] = []
	for region: Dictionary in game.region_map.regions:
		if not game.is_open(region["id"]):
			closed.append(region["id"])
	return closed


## The regions the species can get to but not live in yet, which the board shades lighter
## than closed ones. None without the three trees.
static func harsh_regions(game: RefCounted) -> Array[int]:
	var harsh: Array[int] = []
	if game.three == null:
		return harsh
	for region: Dictionary in game.region_map.regions:
		if game.is_open(region["id"]) and not game.lives_in(region["id"]):
			harsh.append(region["id"])
	return harsh


## The regions the coming event warns with a line around them. A global event warns none: a
## line around the whole planet tells nothing, and its banner says it.
static func warned_regions(game: RefCounted, event: Dictionary) -> Array[int]:
	var warned: Array[int] = []
	if game.event_types[event["event_id"]]["scope"] != EventCatalog.GLOBAL:
		warned.assign(event["regions"])
	return warned


## The events that strike now and those announced, as HexBoard.show_weather() takes them.
static func weather(game: RefCounted) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for event: Dictionary in game.active_at(game.turn):
		shown.append(_weather_of(game, event, true))
	for event: Dictionary in game.upcoming(GameState.ANNOUNCE_TURNS):
		shown.append(_weather_of(game, event, false))
	return shown


static func _weather_of(game: RefCounted, event: Dictionary, striking: bool) -> Dictionary:
	var event_id: String = event["event_id"]
	return {
		"key": "%s@%d" % [event_id, event["start_turn"]],
		"event_id": event_id,
		"regions": event["regions"],
		"global": game.event_types[event_id]["scope"] == EventCatalog.GLOBAL,
		"striking": striking,
	}
