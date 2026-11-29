## Planet, life chemistry and region map → this game's part of the handmade skill tree:
## every trait that the planet and the chemistry allow, whose needs_region has a biome on
## the map, and that a chain of such traits reaches from tier 1. A trait needs one of its
## parents, not all of them. A trait below the top tier that leads to no other trait of
## the tree is left out, so every branch goes on to the top tier.
##
##   var tree := SkillTree.build(planet, chemistry["id"], region_map)
##   var tier_one := tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 1)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const TOP_TIER: int = TraitCatalog.TIERS[-1]


## The traits of the tree, in catalog order.
static func build(planet: Planet, chemistry_id: String, region_map: RefCounted) -> Array:
	var biomes := {}
	for region: Dictionary in region_map.regions:
		biomes[region["biome"]] = true
	var possible := TraitPicker.possible_traits(planet, chemistry_id)
	return prune(
		reachable(possible.filter(func(entry: Dictionary) -> bool: return fits_map(entry, biomes)))
	)


## The traits of possible that a chain of possible traits reaches from tier 1, in order.
static func reachable(possible: Array) -> Array:
	var reached := {}
	# The catalog checks that a parent has a lower tier, so one pass per tier reaches all.
	for tier: int in TraitCatalog.TIERS:
		for entry: Dictionary in possible:
			if int(entry["tier"]) == tier and _has_reached_parent(entry, reached):
				reached[entry["id"]] = true
	return possible.filter(func(entry: Dictionary) -> bool: return reached.has(entry["id"]))


## The traits of tree without its dead ends, traits below the top tier that no trait of
## the tree comes after. Repeats, since a removal can leave a parent lone. Only childless
## traits go, so no kept trait loses a parent.
static func prune(tree: Array) -> Array:
	var kept := tree
	while true:
		var parents := {}
		for entry: Dictionary in kept:
			for id: String in entry.get("after", []):
				parents[id] = true
		var next := kept.filter(
			func(entry: Dictionary) -> bool:
				return int(entry["tier"]) == TOP_TIER or parents.has(entry["id"])
		)
		if next.size() == kept.size():
			break
		kept = next
	return kept


## True when the trait has no needs_region, or one of its biomes is a key of biomes.
static func fits_map(entry: Dictionary, biomes: Dictionary) -> bool:
	var needed: Array = entry.get("needs_region", [])
	return needed.is_empty() or needed.any(func(id: String) -> bool: return biomes.has(id))


static func _has_reached_parent(entry: Dictionary, reached: Dictionary) -> bool:
	var parents: Array = entry.get("after", [])
	return parents.is_empty() or parents.any(func(id: String) -> bool: return reached.has(id))
