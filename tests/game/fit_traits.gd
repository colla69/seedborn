## Traits for tests that need a set fit. Fit comes from the stats weighed by the land, so
## a trait of at() takes every stat to zero but Cunning, which weighs 1 for growth, and
## level_lands() makes every land weigh 1. Then the fit is Cunning × FIT_MAX / FIT_REFERENCE.
## Give a species one such trait: the changes of two add up.
##
##   var game := FitTraits.level_lands(game_with([FitTraits.at(25)]))  # fit 25 everywhere
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const CARRIER := "cunning"


## Drift that never counts a skip.
class NoDrift:
	extends "res://src/game/trait_drift.gd"

	func count_skip(_game: RefCounted) -> void:
		pass


## A trait with no requires whose stats give fit, from 0 to FIT_MAX, in a level land.
static func at(fit: int) -> Dictionary:
	var stats := {}
	for id: String in TraitStats.ids():
		stats[id] = -TraitStats.BASE
	stats[CARRIER] = (
		ceili(fit * GameState.FIT_REFERENCE / float(GameState.FIT_MAX)) - TraitStats.BASE
	)
	return {"requires": {}, "stats": stats}


static func full() -> Dictionary:
	return at(GameState.FIT_MAX)


static func none() -> Dictionary:
	return at(0)


## The game with its traits kept: in level lands no stat is needed, so a trait of at()
## would drift away after TraitDrift.DRIFT_SKIPS skips and take the set fit with it.
static func without_drift(game: RefCounted) -> RefCounted:
	game.drift = NoDrift.new()
	return game


## The game with every land weighing each stat 1.
static func level_lands(game: RefCounted) -> RefCounted:
	for biome_id: String in game.land_weights:
		game.land_weights[biome_id] = {}
	return game
