## The texts of the end panel that explain how the species died out, from decline.gd's
## fall(): how far they fell and how fast, the biggest causes with their share, and what
## could have helped. Each text is empty when the game kept no skip.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Decline := preload("res://src/game/decline.gd")

const CAUSES_HEADING := "What they died of"
const MAX_CAUSES := 3
const GLOBAL_SCOPE := "global"
const NAMES := {
	GameState.DEATH_HUNGER: "Hunger",
	GameState.DEATH_PREDATORS: "Predators",
	GameState.DEATH_RIVALS: "Fights with rivals",
	GameState.DEATH_TRAVEL: "Lost on the way",
	GameState.DEATH_LAND: "The land is too harsh",
	Decline.TOO_FEW_BIRTHS: "Too few births",
}
const EVENT_WHY := (
	"While the %s lasted, too few were born to replace the old. The longer a species lives,"
	+ " the less it loses: Toughness and Hardiness lengthen its life."
)
const WHY := {
	GameState.DEATH_HUNGER:
	(
		"There were more of them than the land could feed."
		+ " It helps to spread early and to evolve for the land."
	),
	GameState.DEATH_PREDATORS:
	(
		"Predators ate more of them than were born."
		+ " It helps to evolve a trait that protects against them, or to move away."
	),
	GameState.DEATH_RIVALS:
	(
		"They lost their fights with rivals. It helps to attack only where the fight looks"
		+ " good, and to leave land you cannot hold."
	),
	GameState.DEATH_TRAVEL:
	(
		"Too many died on the way to new land."
		+ " It helps to move less often and to land that is near."
	),
	GameState.DEATH_LAND:
	(
		"They went where they could not live, and nobody was born there."
		+ " It helps to take an answer the land calls for, or to go back."
	),
	Decline.TOO_FEW_BIRTHS:
	(
		"Too few were born to replace the old, because the land did not suit them."
		+ " It helps to evolve for the land."
	),
}


## "In their last 5,000 years they fell from 233,000 in 62 regions to none."
static func fall_text(game: GameState) -> String:
	var fall: Dictionary = game.decline.fall()
	if fall.is_empty():
		return ""
	var regions: int = fall["regions"]
	return (
		"In their last %s they fell from %s in %s to none."
		% [
			GameState.years_text(fall["skips"]),
			GameState.grouped(fall["population"]),
			"1 region" if regions == 1 else "%s regions" % GameState.grouped(regions),
		]
	)


## The heading and at most MAX_CAUSES lines, such as "Ice Age, over the whole planet: 84%".
## A cause that rounds below 1% is left out, except the biggest.
static func causes_text(game: GameState) -> String:
	var causes: Array = game.decline.fall().get("causes", [])
	if causes.is_empty():
		return ""
	var lines: Array[String] = [CAUSES_HEADING]
	for index: int in mini(causes.size(), MAX_CAUSES):
		var cause: Dictionary = causes[index]
		if index > 0 and cause["percent"] < 1:
			break
		lines.append("%s: %d%%" % [cause_name(game, cause["key"]), cause["percent"]])
	return "\n".join(lines)


## What could have helped against the biggest cause.
static func why_text(game: GameState) -> String:
	var causes: Array = game.decline.fall().get("causes", [])
	if causes.is_empty():
		return ""
	var key: String = causes[0]["key"]
	if key.begins_with(Decline.EVENT_PREFIX):
		return EVENT_WHY % event_type(game, key)["name"]
	return WHY.get(key, "")


## A trait of decline.gd's missed(), as its button on the end panel shows it: "Basalt
## Scraps: 2,600 alive in place of 1,100 in the Plains".
static func missed_text(game: GameState, remedy: Dictionary) -> String:
	var biome: String = game.region_map.regions[remedy["region_id"]]["biome"]
	return (
		"%s: %s alive in place of %s in the %s"
		% [
			remedy["entry"]["name"],
			GameState.grouped(remedy["left"]),
			GameState.grouped(remedy["without"]),
			game.biome_name(biome),
		]
	)


## The name of a loss key of decline.gd, as the end panel shows it: a whole-planet event
## says so.
static func cause_name(game: GameState, key: String) -> String:
	var name := loss_name(game, key)
	if is_global_event(game, key):
		name += ", over the whole planet"
	return name


## The name of a loss key of decline.gd, as the player reads it: "Hunger", "Ice Age".
static func loss_name(game: GameState, key: String) -> String:
	if key.begins_with(Decline.EVENT_PREFIX):
		return event_type(game, key)["name"]
	return NAMES.get(key, key.capitalize())


static func is_global_event(game: GameState, key: String) -> bool:
	if not key.begins_with(Decline.EVENT_PREFIX):
		return false
	return event_type(game, key).get("scope", "") == GLOBAL_SCOPE


## The event type of a loss key that begins with Decline.EVENT_PREFIX.
static func event_type(game: GameState, key: String) -> Dictionary:
	return game.event_types[key.trim_prefix(Decline.EVENT_PREFIX)]
