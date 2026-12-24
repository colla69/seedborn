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
	if not game.is_open(region_id):
		lines.insert(1, "Closed. Opened by: %s" % ", ".join(game.openers_of(region_id)))
	elif not game.lives_in(region_id):
		lines.insert(1, BoardMarks.HARSH_TEXT)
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
	var evolvable: Array[String] = game.traits_evolvable_in(region["biome"])
	if not evolvable.is_empty():
		lines.append("Here you can evolve: %s" % ", ".join(evolvable))
	lines.insert(1, biome.get("line", ""))  # last, so the lines inserted at 1 stay under it
	return "\n".join(lines)


static func _events_hitting(candidates: Array, region_id: int) -> Array:
	return candidates.filter(
		func(event: Dictionary) -> bool: return event["regions"].has(region_id)
	)
