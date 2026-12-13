## The map screen's line about a fight of game.contact.fights. Not the narrator's text.
## Plain data, so it is tested headless.
##
##   FightNews.text(game, game.contact.fights[0])  # "Lost the fight for Plains to the ..."
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")


## Such as "Lost the fight for Plains to the Velkari: 23 died", and under it the stats
## that decided it, as FightRule.fight_text() gives them.
static func text(game: RefCounted, fight: Dictionary) -> String:
	return "%s\n%s" % [_outcome(game, fight), fight["stats"]]


static func _outcome(game: RefCounted, fight: Dictionary) -> String:
	var region: String = game.biome_name(game.region_map.regions[fight["region"]]["biome"])
	var rival: String = game.rivals[fight["rival"]]["name"]
	var count: int = fight["count"]
	if fight["by_species"]:
		if fight["won"]:
			return "Won %s from the %s: %s moved in" % [region, rival, GameState.grouped(count)]
		return (
			"Lost the fight for %s to the %s: %s died" % [region, rival, GameState.grouped(count)]
		)
	if fight["won"]:
		return "The %s attacked %s and lost" % [rival, region]
	return "The %s took %s: %s died" % [rival, region, GameState.grouped(count)]
