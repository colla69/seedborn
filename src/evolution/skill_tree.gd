## Planet and life chemistry → this game's part of the handmade skill tree: every trait
## that the planet and the chemistry allow, and that a chain of such traits reaches from
## tier 1. A trait needs one of its parents, not all of them.
##
##   var tree := SkillTree.build(planet, chemistry["id"])
##   var tier_one := tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 1)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


## The traits of the tree, in catalog order.
static func build(planet: Planet, chemistry_id: String) -> Array:
	return reachable(TraitPicker.possible_traits(planet, chemistry_id))


## The traits of possible that a chain of possible traits reaches from tier 1, in order.
static func reachable(possible: Array) -> Array:
	var reached := {}
	# The catalog checks that a parent has a lower tier, so one pass per tier reaches all.
	for tier: int in TraitCatalog.TIERS:
		for entry: Dictionary in possible:
			if int(entry["tier"]) == tier and _has_reached_parent(entry, reached):
				reached[entry["id"]] = true
	return possible.filter(func(entry: Dictionary) -> bool: return reached.has(entry["id"]))


static func _has_reached_parent(entry: Dictionary, reached: Dictionary) -> bool:
	var parents: Array = entry.get("after", [])
	return parents.is_empty() or parents.any(func(id: String) -> bool: return reached.has(id))
