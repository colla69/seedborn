## Seed, planet and region map → this game's skill tree of TRAIT_COUNT traits: the seed of
## life as the root, and the traits that trait_generator.gd makes for the planet, its life
## chemistry and the biomes on the map. Every biome on the map has a tier 1 trait that
## opens it, every tier 1 and tier 2 trait leads on to tier 3, and a few tier 3 traits
## exclude each other.
##
##   var tree := SkillTree.build(world_seed, planet, region_map)
##   var tier_one := tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 1)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")

const TRAIT_COUNT := 50


## The root first, then the generated traits branch by branch.
static func build(world_seed: int, planet: Planet, region_map: RefCounted) -> Array:
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	var tree: Array = [TraitPicker.seed_of_life()]
	tree.append_array(
		TraitGenerator.generate(
			world_seed, planet, chemistry_id, biomes_on(region_map), TRAIT_COUNT - 1
		)
	)
	return tree


## The biome ids of the map's regions, each once, in region order.
static func biomes_on(region_map: RefCounted) -> Array[String]:
	var biomes: Array[String] = []
	for region: Dictionary in region_map.regions:
		if not biomes.has(region["biome"]):
			biomes.append(region["biome"])
	return biomes
