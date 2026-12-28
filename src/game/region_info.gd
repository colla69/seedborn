## The info box text of a tapped hex: its biome and fit, what grows it, its conditions,
## and who and what lives or comes there.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const BoardMarks := preload("res://src/game/board_marks.gd")
const PredatorInfo := preload("res://src/game/predator_info.gd")
const RivalInfo := preload("res://src/game/rival_info.gd")
const ShrinkInfo := preload("res://src/game/shrink_info.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const Remedies := preload("res://src/game/remedies.gd")

const CLOSED_TEXT := "Closed. Opened by: %s"
const UNREACHABLE := "Closed. Nothing on your trees gets them there."
const LIVE_BY_TEXT := "They could live here with: %s"
const WAY_CLOSED_TEXT := "Closed. To get there: %s."
const WAY_LIVE_TEXT := "To live here: %s."


## biomes holds each biome of data/biomes.json by its id.
static func text(game: GameState, biomes: Dictionary, region_id: int) -> String:
	var region: Dictionary = game.region_map.regions[region_id]
	var base_dials: Dictionary = region["dials"]
	var dials: Dictionary = game.dials(region_id)
	var dial_texts: Array[String] = []
	for dial: String in dials:
		var dial_text := ConditionIcons.value(dial, dials[dial])
		if dials[dial] != base_dials[dial]:
			dial_text += " (%+d)" % (int(dials[dial]) - int(base_dials[dial]))
		dial_texts.append(dial_text)
	var biome: Dictionary = biomes.get(region["biome"], {})
	var lines: Array[String] = [
		"%s — fit %d%%" % [biome.get("name", region["biome"]), game.fit(region_id)],
		"Grows by: %s" % ShrinkInfo.heaviest(game, StatScore.GROWTH, region_id),
		"  ".join(dial_texts),
	]
	_add_three_trees(game, region["biome"], region_id, lines)
	var rival: int = game.rival_at(region_id)
	if rival != GameState.NO_RIVAL:
		lines.insert(1, RivalInfo.text(game, rival, region_id))
		lines.insert(2, RivalInfo.niche_text(game, rival))
	var predator_text := PredatorInfo.text(game, region_id)
	if not predator_text.is_empty():
		lines.insert(1, predator_text)
	var shrink_text := ShrinkInfo.text(game, region_id)
	if not shrink_text.is_empty():
		lines.insert(1, shrink_text)
	for event: Dictionary in _events_hitting(game.upcoming(GameState.ANNOUNCE_TURNS), region_id):
		var event_type: Dictionary = game.event_types[event["event_id"]]
		var when := GameState.years_text(event["start_turn"] - game.turn)
		var changes := ConditionIcons.changes(event_type["modifiers"])
		var endure := ShrinkInfo.heaviest(game, StatScore.EVENT, region_id)
		lines.append(
			"%s in about %s: %s. Endure by: %s" % [event_type["name"], when, changes, endure]
		)
	lines.insert(1, biome.get("line", ""))  # last, so the lines inserted at 1 stay under it
	return "\n".join(lines)


## A closed land names the traits that get there, and a land they can
## get to but not live in names the traits and answers that let them live there.
static func _add_three_trees(
	game: GameState, biome: String, region_id: int, lines: Array[String]
) -> void:
	if Remedies.ThreeTreeGame.has_parts(game.three):
		_add_parts(game, biome, region_id, lines)
	elif not game.is_open(region_id):
		var openers := game.openers_of(region_id)
		lines.insert(1, CLOSED_TEXT % ", ".join(openers) if not openers.is_empty() else UNREACHABLE)
	elif not game.lives_in(region_id):
		var settlers := three_settlers(game, biome)
		if not settlers.is_empty():
			lines.insert(1, LIVE_BY_TEXT % ", ".join(settlers))
		lines.insert(1, BoardMarks.HARSH_TEXT)


## On the part trees: what Remedies.helps() finds for the land's "reach" while it is
## closed, else for its "live" while they cannot live there.
static func _add_parts(
	game: GameState, biome: String, region_id: int, lines: Array[String]
) -> void:
	var land := ThreeTrees.land(biome)
	if not game.is_open(region_id):
		var openers := Remedies.helps(game, land.get("reach", []), biome)
		lines.insert(1, help_line(openers, CLOSED_TEXT, WAY_CLOSED_TEXT, UNREACHABLE))
	elif not game.lives_in(region_id):
		var settlers := Remedies.helps(game, land.get("live", []), biome)
		var line := help_line(settlers, LIVE_BY_TEXT, WAY_LIVE_TEXT, "")
		if not line.is_empty():
			lines.insert(1, line)
		lines.insert(1, BoardMarks.HARSH_TEXT)


## The line for a Remedies.helps() result: listed in the names format, as a way in the
## way format, or none when nothing helps.
static func help_line(help: Dictionary, names: String, way: String, none: String) -> String:
	if help["names"].is_empty():
		return none
	if help["way"]:
		return way % Remedies.way_text(help["names"])
	return names % ", ".join(help["names"])


## The names of the traits the species could still take that would let it live in the
## biome, then the names of the open offers of the group there that would. Not for the
## home biome, where life can always live.
static func three_settlers(game: GameState, biome: String) -> Array[String]:
	var needs: Array = ThreeTrees.land(biome).get("live", [])
	var names: Array[String] = game.three.growth.names_giving(needs, biome)
	for offer: Dictionary in game.three.groups.offers(biome):
		var found := ThreeTrees.answer(offer["danger"], offer["tree"], offer["level"])
		if offer["open"] and (found["abilities"] as Array).any(needs.has):
			names.append(found["name"])
	return names


static func _events_hitting(candidates: Array, region_id: int) -> Array:
	return candidates.filter(
		func(event: Dictionary) -> bool: return event["regions"].has(region_id)
	)
