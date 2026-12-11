## What a trait answers at the moment the species unlocks it, for the book to tell the trait
## as the answer to something that happened (issue #185). Each reason is a fact of the game,
## never a guess, so the book never claims a reason the game does not support:
## - "opens": the id of a region next to one they hold, closed to them, that the trait opens,
##   and "opens_name", its name as HomeLands.wanted_name() tells it;
## - "hunters": the id of a region they hold whose predators the trait protects against.
## Regions are told by id, since two lands of one biome share a name (issue #185, seed 12).
## A reason that does not hold is left out. No event is a reason, since fit ignores events
## and event deaths do not depend on traits. Call before the trait is added to game.unlocked,
## since a land it opens counts as closed only before.
##
##   var why := UnlockReasons.of(game, "squat_shell")   # {"hunters": 3}
extends RefCounted

const HomeLands := preload("res://src/story/home_lands.gd")
const NONE := -1


static func of(game: RefCounted, trait_id: String) -> Dictionary:
	var why := {}
	var opens := _land_opened(game, trait_id)
	if opens != NONE:
		why["opens"] = opens
		why["opens_name"] = HomeLands.wanted_name(game, opens)
	var hunters := _hunters_warded(game, trait_id)
	if hunters != NONE:
		why["hunters"] = hunters
	return why


static func _land_opened(game: RefCounted, trait_id: String) -> int:
	for region_id: int in game.populations:
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			if game.is_open(neighbor):
				continue
			var biome: String = game.region_map.regions[neighbor]["biome"]
			if game.tree_index.opens(trait_id, biome, game.tree, game.opened_by):
				return neighbor
	return NONE


static func _hunters_warded(game: RefCounted, trait_id: String) -> int:
	for region_id: int in game.populations:
		if not game.predators.has(region_id):
			continue
		if game._predator_kind(region_id)["protected_by"].has(trait_id):
			return region_id
	return NONE
