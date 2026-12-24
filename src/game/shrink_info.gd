## Why a region shrinks: the regions where the species died faster than it was born in
## the current skip, and the lines of a region's info box that name the causes and what
## helps against each.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Bond := preload("res://src/game/bond.gd")
const Decline := preload("res://src/game/decline.gd")
const EndInfo := preload("res://src/game/end_info.gd")

const EVENT_LINE := (
	"%s: %s. Too few are born to replace the old."
	+ " Long lives lose less: Toughness and Hardiness."
)


## The held regions whose deaths in the current skip exceed their births.
static func shrinking(game: GameState) -> Array[int]:
	var found: Array[int] = []
	for region_id: int in game.populations:
		if _loss(game, region_id) > 0:
			found.append(region_id)
	return found


## Empty when the region is not shrinking. The causes are the losses of decline.gd, so old
## age is never one: the old whom no birth replaced count for the event that cut the births,
## or as too few births.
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
	for cause: Dictionary in game.decline.region_causes(region_id):
		lines.append(_cause_line(game, region_id, cause["key"], cause["count"]))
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
	if cause.begins_with(Decline.EVENT_PREFIX):
		var line := EVENT_LINE % [EndInfo.loss_name(game, cause), number]
		return line if EndInfo.is_global_event(game, cause) else line + " Or move away."
	match cause:
		Decline.TOO_FEW_BIRTHS:
			return (
				"%s: %s. The land fits them badly (fit %d%%). Evolve: %s"
				% [
					EndInfo.loss_name(game, cause),
					number,
					game.fit(region_id),
					heaviest(game, StatScore.GROWTH, region_id)
				]
			)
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
		GameState.DEATH_RIVALS:
			return (
				"Fights with rivals: %s. Hold by: %s, or leave the region to them."
				% [number, heaviest(game, StatScore.DEFENCE, region_id)]
			)
		GameState.DEATH_LAND:
			return (
				(
					"The land is too harsh: %s. Nobody is born here."
					+ " Take an answer it calls for, or move away."
				)
				% number
			)
		GameState.DEATH_TRAVEL:
			return (
				"Lost on the way here: %s. Moving costs fewer with: %s."
				% [number, heaviest(game, StatScore.MOVE, region_id)]
			)
	return "%s: %s." % [EndInfo.loss_name(game, cause), number]
