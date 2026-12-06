## What a trait answers at the moment the species unlocks it, for the book to tell the trait
## as the answer to something that happened (issue #185). Each reason is a fact of the game,
## never a guess, so the book never claims a reason the game does not support:
## - "event": the index in game.events of the first event, announced or striking, over a
##   region they hold, whose land the trait fits while it strikes and not without it;
## - "opens": the name of a land next to one they hold, closed to them, that the trait opens;
## - "hunters": the name of a land they hold whose predators the trait protects against.
## A reason that does not hold is left out. Call before the trait is added to game.unlocked,
## since a land it opens counts as closed only before.
##
##   var why := UnlockReasons.of(game, "squat_shell")   # {"event": 2}
extends RefCounted

const Conditions := preload("res://src/evolution/conditions.gd")


static func of(game: RefCounted, trait_id: String) -> Dictionary:
	var why := {}
	var requires: Dictionary = game._tree_entry(trait_id)["requires"]
	var event := _event_answered(game, requires)
	if event >= 0:
		why["event"] = event
	var opens := _land_opened(game, trait_id)
	if not opens.is_empty():
		why["opens"] = opens
	var hunters := _hunters_warded(game, trait_id)
	if not hunters.is_empty():
		why["hunters"] = hunters
	return why


static func _event_answered(game: RefCounted, requires: Dictionary) -> int:
	var facing: Array = game.active_at(game.turn) + game.upcoming(game.ANNOUNCE_TURNS)
	for event: Dictionary in facing:
		for region_id: int in event["regions"]:
			if not game.populations.has(region_id):
				continue
			if (
				_meets(game, region_id, [event], requires)
				and not _meets(game, region_id, [], requires)
			):
				return game.events.find(event)
	return -1


static func _meets(game: RefCounted, region_id: int, hitting: Array, requires: Dictionary) -> bool:
	var dials: Dictionary = game._dials_with(region_id, hitting)
	dials[Conditions.CHEMISTRY_DIAL] = game.chemistry["id"]
	return Conditions.meets(dials, requires)


static func _land_opened(game: RefCounted, trait_id: String) -> String:
	for region_id: int in game.populations:
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			if game.is_open(neighbor):
				continue
			var biome: String = game.region_map.regions[neighbor]["biome"]
			if game.opened_by.get(biome, []).has(trait_id):
				return game._region_names[neighbor]
	return ""


static func _hunters_warded(game: RefCounted, trait_id: String) -> String:
	for region_id: int in game.populations:
		if not game.predators.has(region_id):
			continue
		if game._predator_kind(region_id)["protected_by"].has(trait_id):
			return game._region_names[region_id]
	return ""
