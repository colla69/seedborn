## Planet and life chemistry → what life can become: the catalog traits they allow,
## and the one it starts with, the seed of life.
##
##   var planet := PlanetGenerator.generate(world_seed, true)
##   var chemistry := ChemistryPicker.chemistry(world_seed, planet)
##   var tree := SkillTree.build(planet, chemistry["id"], region_map)
##   var first := TraitPicker.starting_traits(tree)
extends RefCounted

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

static var _catalog: RefCounted


## Every catalog trait whose requires the planet and the chemistry meet, in catalog order.
static func possible_traits(planet: Planet, chemistry_id: String) -> Array:
	var dials := planet.to_dict()
	dials[Conditions.CHEMISTRY_DIAL] = chemistry_id
	return _shipped_catalog().traits.filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
	)


## The root of the game's skill tree (from SkillTree.build), the seed of life, alone.
## It needs no random draw, so the child seed derive(seed, "evolution") draws nothing.
static func starting_traits(tree: Array) -> Array:
	return tree.filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == TraitCatalog.ROOT_TIER
	)


static func _shipped_catalog() -> RefCounted:
	if _catalog == null:
		_catalog = TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
		assert(_catalog.errors.is_empty(), str(_catalog.errors))
	return _catalog
