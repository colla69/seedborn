## What a trait that is not unlocked yet would do for the species on this map: where it
## fits, how it would change the fit of the held regions, and which traits it opens.
## Plain data, so it is tested headless; the tree screen only shows it. It lives beside
## GameState and not in it, since GameState is at its limit of public methods.
##
##   TraitWorth.fit_changes(game, "gills")  # [{"region_id": 3, "now": 40, "with": 60}]
extends RefCounted

const Conditions := preload("res://src/evolution/conditions.gd")


## Ids of the regions of the map whose dials this turn meet the trait's requires.
static func regions_fitting(game: RefCounted, trait_id: String) -> Array[int]:
	var requires: Dictionary = _entry(game, trait_id)["requires"]
	var ids: Array[int] = []
	for region: Dictionary in game.region_map.regions:
		if Conditions.meets(_dials(game, region["id"]), requires):
			ids.append(region["id"])
	return ids


## Whether the species holds the region or a neighbor of it.
static func is_near(game: RefCounted, region_id: int) -> bool:
	if game.populations.has(region_id):
		return true
	return game.region_map.regions[region_id]["neighbors"].any(
		func(id: int) -> bool: return game.populations.has(id)
	)


## GameState.fit() as it would be with the trait unlocked.
static func fit_with_trait(game: RefCounted, region_id: int, trait_id: String) -> int:
	if game.unlocked.has(trait_id):
		return game.fit(region_id)
	# Unlocked for the one call, so the fit rule stays in GameState alone.
	game.unlocked.append(trait_id)
	var with_trait: int = game.fit(region_id)
	game.unlocked.pop_back()
	return with_trait


## Each held region whose fit the trait would change, as {"region_id", "now", "with"}:
## the biggest change first and, of equal changes, the lower region id first.
static func fit_changes(game: RefCounted, trait_id: String) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	for region_id: int in game.populations:
		var now: int = game.fit(region_id)
		var with_trait := fit_with_trait(game, region_id, trait_id)
		if with_trait != now:
			changes.append({"region_id": region_id, "now": now, "with": with_trait})
	changes.sort_custom(_bigger_change_first)
	return changes


## Names of the traits in this game's tree that have trait_id as a parent.
static func opens(game: RefCounted, trait_id: String) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in game.tree:
		if entry.get("after", []).has(trait_id):
			names.append(entry["name"])
	return names


static func _bigger_change_first(a: Dictionary, b: Dictionary) -> bool:
	var a_change := absi(a["with"] - a["now"])
	var b_change := absi(b["with"] - b["now"])
	if a_change != b_change:
		return a_change > b_change
	return a["region_id"] < b["region_id"]


static func _entry(game: RefCounted, trait_id: String) -> Dictionary:
	for entry: Dictionary in game.tree:
		if entry["id"] == trait_id:
			return entry
	return {}


## The dials GameState.fit() checks the traits against.
static func _dials(game: RefCounted, region_id: int) -> Dictionary:
	var region_dials: Dictionary = game.dials(region_id)
	region_dials[Conditions.CHEMISTRY_DIAL] = game.chemistry["id"]
	return region_dials
