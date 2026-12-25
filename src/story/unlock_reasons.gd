## What a trait answers at the moment the species unlocks it, for the book to tell the trait
## as the answer to something that happened (issue #185). Each reason is a fact of the game,
## never a guess, so the book never claims a reason the game does not support:
## - "opens": the id of a region next to one they hold, closed to them, that the trait opens,
##   and "opens_name", its name.
## Regions are told by id, since two lands of one biome share a name (issue #185, seed 12).
## A reason that does not hold is left out. No event is a reason, since fit ignores events
## and event deaths do not depend on traits. Call before the trait is taken, since a land it
## opens counts as closed only before. A land is closed while the species cannot get into
## it or live in it.
##
##   var why := UnlockReasons.of(game, "gills", "lake")   # {"opens": 3, "opens_name": ...}
extends RefCounted

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const NONE := -1
const SPARK_ID := TraitCatalog.SPARK_ID


## biome is the land of the group an answer is for, "" for a step.
static func of(game: RefCounted, trait_id: String, biome := "") -> Dictionary:
	var why := {}
	var opens := _land_opened(game, trait_id, biome)
	if opens != NONE:
		why["opens"] = opens
		why["opens_name"] = game._region_names[opens]
	return why


## The first region next to one the species holds, closed to it now, that it could get
## into and live in with the trait taken for the group in biome. The Spark opens no land.
static func _land_opened(game: RefCounted, trait_id: String, biome: String) -> int:
	if trait_id == SPARK_ID:
		return NONE
	var closed: Array[int] = []
	for region_id: int in game.populations:
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			var shut: bool = not game.is_open(neighbor) or not game.lives_in(neighbor)
			if shut and not closed.has(neighbor):
				closed.append(neighbor)
	if closed.is_empty():
		return NONE
	var first_opened := func() -> int:
		for neighbor: int in closed:
			if game.is_open(neighbor) and game.lives_in(neighbor):
				return neighbor
		return NONE
	# try_with() is static; called on the game's own trees, it needs no preload of their
	# script, which preloads this one.
	return game.three.try_with(game.three, trait_id, biome, first_opened)
