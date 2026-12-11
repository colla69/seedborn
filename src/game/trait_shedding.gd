## Shedding: the species drops a trait it holds, for no evolution points, and its stat
## changes and effects stop at once. A shed trait can be evolved again at the normal cost,
## which counts the traits the species holds now. It lives beside GameState and not in
## it, since GameState is at its limit of lines.
##
##   if TraitShedding.why_not(game, "fin_tail") == "":
##       TraitShedding.shed(game, "fin_tail")
extends RefCounted

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


## "" when the species can shed the trait now, or else the reason it cannot, for the
## player to read on the Shed button.
static func why_not(game: RefCounted, trait_id: String) -> String:
	if not game.unlocked.has(trait_id):
		return "They do not have it."
	var entry: Dictionary = game.tree_index.entry(game.tree, trait_id)
	if int(entry["tier"]) == TraitCatalog.ROOT_TIER:
		return "The seed of life stays."
	for other: Dictionary in game.species_traits():
		if other.get("after", []).has(trait_id):
			return "%s builds on it" % other["name"]
	var biome := _lived_biome_it_alone_opens(game, trait_id)
	if biome != "":
		return "They live in the %s" % game.biome_name(biome)
	return ""


## Drops the trait, or returns false when why_not() gives a reason. The History logs it,
## and the narrator tells it at the start of the next passage.
static func shed(game: RefCounted, trait_id: String) -> bool:
	if why_not(game, trait_id) != "":
		return false
	var trait_name: String = game.tree_index.entry(game.tree, trait_id)["name"]
	game.unlocked.erase(trait_id)
	game._log(game.HISTORY_EVOLVE, "Shed %s" % trait_name)
	game.narration.note_choice(game, "shed", {"trait": trait_name})
	return true


## The biome of a region the species holds that only this trait keeps open, or "". The
## region where life began stays open without any trait.
static func _lived_biome_it_alone_opens(game: RefCounted, trait_id: String) -> String:
	for region_id: int in game.populations:
		if region_id == game.start_region:
			continue
		var biome: String = game.region_map.regions[region_id]["biome"]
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
