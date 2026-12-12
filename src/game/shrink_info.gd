## Why a region shrinks: the regions where the species died faster than it was born in
## the current skip, and the lines of a region's info box that name the causes and what
## helps against each.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Bond := preload("res://src/game/bond.gd")


## The held regions whose deaths in the current skip exceed their births.
static func shrinking(game: GameState) -> Array[int]:
	var found: Array[int] = []
	for region_id: int in game.populations:
		if _loss(game, region_id) > 0:
			found.append(region_id)
	return found


## Empty when the region is not shrinking. Age is left out of the causes: every region
## has it, and nothing helps against it.
static func text(game: GameState, region_id: int) -> String:
	if not game.populations.has(region_id):
		return ""
	var loss := _loss(game, region_id)
	if loss <= 0:
		return ""
	var lines: Array[String] = [
		(
			"Shrinking: −%s since the last %s years began."
			% [GameState.grouped(loss), GameState.grouped(GameState.SKIP_YEARS)]
		),
	]
	var deaths: Dictionary = game.last_deaths.get(region_id, {})
	var causes: Array[String] = []
	for cause: String in deaths:
		if cause != GameState.DEATH_AGE and int(deaths[cause]) > 0:
			causes.append(cause)
	causes.sort_custom(func(a: String, b: String) -> bool: return deaths[a] > deaths[b])
	for cause: String in causes:
		lines.append(_cause_line(game, region_id, cause, deaths[cause]))
	return "\n".join(lines)


## The species' three heaviest stats for the situation in the region: "STL 5 · SEN 4 · TGH 3".
static func heaviest(game: GameState, situation: String, region_id: int) -> String:
	var stats := Bond.species_stats(game)
	return StatScore.heaviest_text(stats, situation, game.weights_of(region_id))


## Deaths minus births in the current skip.
static func _loss(game: GameState, region_id: int) -> int:
	var died := 0
	var deaths: Dictionary = game.last_deaths.get(region_id, {})
	for cause: String in deaths:
		died += int(deaths[cause])
	return died - int(game.last_births.get(region_id, 0))


static func _cause_line(game: GameState, region_id: int, cause: String, count: int) -> String:
	var number := GameState.grouped(count)
	match cause:
		GameState.DEATH_HUNGER:
			return (
				"Hunger: %s. Too many for the food here (fit %d%%). Move some away, or evolve: %s"
				% [number, game.fit(region_id), heaviest(game, StatScore.GROWTH, region_id)]
			)
		GameState.DEATH_PREDATORS:
			return (
				"Predators: %s. Escape by: %s, or move away."
				% [number, heaviest(game, StatScore.PREDATOR, region_id)]
			)
		GameState.DEATH_EVENTS:
			return (
				"Events: %s. Endure by: %s, or move away."
				% [number, heaviest(game, StatScore.EVENT, region_id)]
			)
		GameState.DEATH_RIVALS:
			return (
				"Fights with rivals: %s. Hold by: %s, or leave the region to them."
				% [number, heaviest(game, StatScore.DEFENCE, region_id)]
			)
		GameState.DEATH_TRAVEL:
			return (
				"Lost on the way here: %s. Moving costs fewer with: %s."
				% [number, heaviest(game, StatScore.MOVE, region_id)]
			)
	return "%s: %s." % [cause.capitalize(), number]
