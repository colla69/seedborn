## Shedding: the species drops a trait it holds and gets back half the evolution points it
## paid for it, rounded down; its stat changes and effects stop at once. Starting traits
## and mutations cost nothing, so they give nothing back. A shed trait can be evolved
## again at the normal cost, which counts the traits the species holds now. It lives
## beside GameState and not in it, since GameState is at its limit of lines.
##
##   if TraitShedding.why_not(game, "fin_tail") == "":
##       TraitShedding.shed(game, "fin_tail")
extends RefCounted

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


## "" when the species can shed the trait now, or else the reason it cannot, for the
## player to read on the Shed button.
## On the three trees, an answer is shed from the group in group_biome.
static func why_not(game: RefCounted, trait_id: String, group_biome := "") -> String:
	if game.three != null:
		return game.three.why_not_shed(trait_id, group_biome)
	return _why_not_on_old_tree(game, trait_id)


static func _why_not_on_old_tree(game: RefCounted, trait_id: String) -> String:
	if not game.unlocked.has(trait_id):
		return "They do not have it."
	if game.split.waits():
		return game.split.WAITS_REASON
	var entry: Dictionary = game.tree_index.entry(game.tree, trait_id)
	if int(entry["tier"]) == TraitCatalog.ROOT_TIER:
		return "The seed of life stays."
	# Every held trait, also one reshaped away: it still needs its parents.
	for held_id: String in game.unlocked:
		var other: Dictionary = game.tree_index.entry(game.tree, held_id)
		if other.get("after", []).has(trait_id):
			return "%s builds on it" % other["name"]
	var biome := _lived_biome_it_alone_opens(game, trait_id)
	if biome != "":
		return "They live in the %s" % game.biome_name(biome)
	return ""


## The evolution points shedding the trait gives back: half its price, rounded down. A
## trait the species did not pay for gives 0.
static func refund(game: RefCounted, trait_id: String) -> int:
	return floori(int(game.paid.get(trait_id, 0)) / 2.0)


## Drops the trait, or returns false when why_not() gives a reason. The History logs it,
## and the narrator tells it at the start of the next passage.
static func shed(game: RefCounted, trait_id: String, group_biome := "") -> bool:
	if game.three != null:
		return game.three.shed(game, trait_id, group_biome)
	if why_not(game, trait_id) != "":
		return false
	var trait_name: String = game.tree_index.entry(game.tree, trait_id)["name"]
	var back := refund(game, trait_id)
	game.unlocked.erase(trait_id)
	game.paid.erase(trait_id)
	game.evolution_points += back
	var line := "Shed %s, +%d EP back" % [trait_name, back] if back > 0 else "Shed %s" % trait_name
	game._log(game.HISTORY_EVOLVE, line)
	game.narration.note_choice(game, "shed", {"trait": trait_name})
	return true


## The biome of a region the species holds that only this trait keeps open, or "". The
## biome where life began stays open without any trait.
static func _lived_biome_it_alone_opens(game: RefCounted, trait_id: String) -> String:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region_id: int in game.populations:
		var biome: String = game.region_map.regions[region_id]["biome"]
		if biome == home:
			continue
		if not game.tree_index.opens(trait_id, biome, game.tree, game.opened_by):
			continue
		var kept_open: bool = game.unlocked.any(
			func(id: String) -> bool:
				return (
					id != trait_id and game.tree_index.opens(id, biome, game.tree, game.opened_by)
				)
		)
		if not kept_open:
			return biome
	return ""
