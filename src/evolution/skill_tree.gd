## Planet, life chemistry and region map → this game's part of the handmade skill tree:
## every trait that the planet and the chemistry allow, whose needs_region has a biome on
## the map, and that a chain of such traits reaches from the root, the seed of life. A
## trait needs one of its parents, not all of them. Every tier 1 and tier 2 trait of the
## tree leads on to tier 3.
##
##   var tree := SkillTree.build(planet, chemistry["id"], region_map)
##   var tier_one := tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 1)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const TOP_TIER := 3


## The traits of the tree, in catalog order.
static func build(planet: Planet, chemistry_id: String, region_map: RefCounted) -> Array:
	var biomes := {}
	for region: Dictionary in region_map.regions:
		biomes[region["biome"]] = true
	return from_possible(TraitPicker.possible_traits(planet, chemistry_id), biomes)


## The tree that the possible traits give on a map with these biomes (biome id → true).
static func from_possible(possible: Array, biomes: Dictionary) -> Array:
	return _without_dead_ends(
		reachable(possible.filter(func(entry: Dictionary) -> bool: return fits_map(entry, biomes)))
	)


## The traits of tree without the branches that stop below the top tier, in order. A trait
## below the top tier with no child in the tree is dropped. That can leave its parent
## without a child, so this repeats until nothing changes. A dropped trait has no child,
## so no trait loses its parent.
static func _without_dead_ends(tree: Array) -> Array:
	var left := tree
	var kept := _drop_dead_ends_once(left)
	while kept.size() < left.size():
		left = kept
		kept = _drop_dead_ends_once(left)
	return kept


static func _drop_dead_ends_once(tree: Array) -> Array:
	return tree.filter(func(entry: Dictionary) -> bool: return _leads_on(entry, tree))


## The traits of possible that a chain of possible traits reaches from a trait without
## parents, in order.
static func reachable(possible: Array) -> Array:
	var reached := {}
	# The catalog checks that a parent has a lower tier, so one pass per tier reaches all.
	for tier: int in TraitCatalog.TIERS:
		for entry: Dictionary in possible:
			if int(entry["tier"]) == tier and _has_reached_parent(entry, reached):
				reached[entry["id"]] = true
	return possible.filter(func(entry: Dictionary) -> bool: return reached.has(entry["id"]))


## True when the trait has no needs_region, or one of its biomes is a key of biomes.
static func fits_map(entry: Dictionary, biomes: Dictionary) -> bool:
	var needed: Array = entry.get("needs_region", [])
	return needed.is_empty() or needed.any(func(id: String) -> bool: return biomes.has(id))


static func _leads_on(entry: Dictionary, tree: Array) -> bool:
	return (
		int(entry["tier"]) >= TOP_TIER
		or tree.any(func(child: Dictionary) -> bool: return child.get("after", []).has(entry["id"]))
	)


static func _has_reached_parent(entry: Dictionary, reached: Dictionary) -> bool:
	var parents: Array = entry.get("after", [])
	return parents.is_empty() or parents.any(func(id: String) -> bool: return reached.has(id))
