## How evolution changes form, "Evolution changes form" in research/concept.md (Skill
## tree). A step either grows a part, so the parent's ability stays beside the new one and
## upkeep rises, or reshapes a part, so the reshaped parent's ability goes. A fusion needs
## both of its parents. Upkeep, the weight of a form, slows growth.
##
## Only the active traits act: held, and not reshaped away by a later held trait. A
## reshaped-away trait still counts as held for its children's "after" and for costs, and
## the lands it opened stay open. The keys are those of TraitCatalog. No random draw. It
## lives beside GameState and not in it, since GameState is at its limit of lines.
##
##   var ids := Forms.active_ids(game, game.unlocked)  # the held traits that still act
##   var factor := Forms.growth_factor(Forms.upkeep(game, ids))
extends RefCounted

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

## Each point of upkeep adds this percent to what growth costs.
const UPKEEP_GROWTH_PERCENT := 1


static func is_fusion(entry: Dictionary) -> bool:
	return entry.get(TraitCatalog.FUSION, false) == true


## Whether the held traits meet the entry's parents: all of them for a fusion, else one.
## An entry without parents has them met.
static func parents_met(entry: Dictionary, held: Array) -> bool:
	var parents: Array = entry.get("after", [])
	var is_held := func(id: String) -> bool: return held.has(id)
	if parents.is_empty():
		return true
	return parents.all(is_held) if is_fusion(entry) else parents.any(is_held)


## The requirement line for the entry's parents, with their names in the tree.
static func parent_line(entry: Dictionary, names: Array[String]) -> String:
	if is_fusion(entry):
		return "After both: %s" % " and ".join(names)
	return "After one of: %s" % ", ".join(names)


## The requirement lines of the entry's "needs_kind", each {"text", "met"}: the species
## must hold that many active traits of the kind at TraitCatalog.NEEDS_KIND_TIER or higher.
static func kind_needs(game: RefCounted, entry: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var needs: Dictionary = entry.get(TraitCatalog.NEEDS_KIND, {})
	for kind: String in needs:
		var held := held_of_kind(game, kind)
		var text := (
			"Hold %d %s traits of tier %d or higher (you hold %d)"
			% [int(needs[kind]), kind, TraitCatalog.NEEDS_KIND_TIER, held]
		)
		lines.append({"text": text, "met": held >= int(needs[kind])})
	return lines


## Whether the species meets the entry's parents and its "needs_kind".
static func needs_met(game: RefCounted, entry: Dictionary) -> bool:
	if not parents_met(entry, game.unlocked):
		return false
	var needs: Dictionary = entry.get(TraitCatalog.NEEDS_KIND, {})
	return needs.keys().all(
		func(kind: String) -> bool: return held_of_kind(game, kind) >= int(needs[kind])
	)


## The number of active traits of the kind at TraitCatalog.NEEDS_KIND_TIER or higher.
static func held_of_kind(game: RefCounted, kind: String) -> int:
	var counted := func(entry: Dictionary) -> bool:
		# An id outside the tree has an empty entry, and counts for no kind.
		var tier := int(entry.get("tier", 0))
		return entry.get("kind", "") == kind and tier >= TraitCatalog.NEEDS_KIND_TIER
	return game.species_traits().filter(counted).size()


## The id of the held trait that reshapes trait_id away, or "".
static func reshaped_by(game: RefCounted, held: Array, trait_id: String) -> String:
	for id: String in held:
		if game.tree_index.entry(game.tree, id).get(TraitCatalog.RESHAPES, "") == trait_id:
			return id
	return ""


## The ids of held that act, in their order: those no trait of held reshapes away.
## Read-only: see stat_sheets.gd.
static func active_ids(game: RefCounted, held: Array) -> Array[String]:
	return game.sheets.of(game, held).ids


## GameState.requirements() of the tree entry. It lives here since GameState is at its
## limit of lines.
static func requirements(game: RefCounted, entry: Dictionary) -> Array:
	for other: String in entry.get("excludes", []):
		if game.unlocked.has(other):
			return [_requirement("Closed by %s" % game._tree_entry(other)["name"], false)]
	var lines: Array = []
	var parents: Array = entry.get("after", [])
	if not parents.is_empty():
		var parents_text := parent_line(entry, game._names_in_tree(parents))
		lines.append(_requirement(parents_text, parents_met(entry, game.unlocked)))
	var biomes: Array = entry.get("needs_region", [])
	if not biomes.is_empty():
		var region_text := "Live in a region of: %s" % game._biome_names(biomes)
		lines.append(_requirement(region_text, game._lives_in_any(biomes)))
	lines.append_array(kind_needs(game, entry))
	var price: int = game.cost(entry["id"])
	var points: int = game.evolution_points
	var points_text := "Costs %d evolution points (you have %d)" % [price, points]
	var points_line: Dictionary = _requirement(points_text, points >= price)
	lines.append(points_line.merged({game.POINTS_REQUIREMENT: true}))
	return lines


static func _requirement(text: String, met: bool) -> Dictionary:
	return {"text": text, "met": met}


## The sum of the upkeep of the active traits of held.
static func upkeep(game: RefCounted, held: Array) -> int:
	return game.sheets.of(game, held).upkeep


## What growth is multiplied by under this much upkeep: 1.0 without upkeep.
static func growth_factor(upkeep_points: int) -> float:
	return 100.0 / (100 + UPKEEP_GROWTH_PERCENT * upkeep_points)
