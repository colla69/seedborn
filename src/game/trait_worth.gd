## What a trait that is not unlocked yet would do for the species on this map: how it
## would change the fit of the held regions, and which traits it opens.
## Plain data, so it is tested headless; the tree screen only shows it. It lives beside
## GameState and not in it, since GameState is at its limit of public methods.
##
##   TraitWorth.fit_changes(game, "gills")  # [{"region_id": 3, "now": 40, "with": 60}]
extends RefCounted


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
