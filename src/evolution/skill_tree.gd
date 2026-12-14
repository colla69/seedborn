## Seed, planet and region map → this game's skill tree of TRAIT_COUNT traits: the seed of
## life as the root, a few rarities, and the traits that trait_generator.gd makes for the
## planet, its life chemistry and the biomes on the map: TIER_SIZES traits at each of five
## tiers, and the Spark of Mind above them. Every biome on the map has a tier 1 trait that
## opens it, every trait below tier 5 leads on, and traits of opposite parts exclude each
## other. Any tier 5 trait leads to the Spark, which also needs SPARK_NEEDS.
##
## A rarity is a handwritten trait of data/traits.json, marked with RARE. The seed picks up
## to RARE_BRANCHES of its top traits that fit the planet, the chemistry and the map, each
## with one line of parents down to tier 1. Its top traits are those of its highest tier
## up to TraitGenerator.TOP_TIER, tier 3 while no handwritten trait is higher. So a new
## rarity needs only its entry in data/traits.json: a top trait, or a trait one follows.
##
##   var tree := SkillTree.build(world_seed, planet, region_map)
##   var tier_one := tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 1)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

## The traits at each tier, the rarities at their tiers included.
const TIER_SIZES := {1: 12, 2: 24, 3: 24, 4: 18, 5: 10}
## The seed of life, the traits of TIER_SIZES and the Spark of Mind.
const TRAIT_COUNT := 90
const RARE_BRANCHES := 2
## The field that marks a rarity in the tree.
const RARE := "rare"
## The Spark's need besides a tier 5 trait. It stands for "brain and sense traits" of
## research/concept.md, since the generator makes no brain kind.
const SPARK_NEEDS := {"sense": 2}
const SPARK_DESCRIPTION := "A flicker behind the eyes: the first thought that knows it is a thought."


## The root first, then the generated traits tier by tier, then the rarities, then the
## Spark of Mind.
static func build(world_seed: int, planet: Planet, region_map: RefCounted) -> Array:
	var biomes := biomes_on(region_map)
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	var rare := rarities(world_seed, TraitPicker.possible_traits(planet, chemistry_id), biomes)
	var sizes := TIER_SIZES.duplicate()
	for entry: Dictionary in rare:
		sizes[int(entry["tier"])] -= 1
	var tree: Array = [TraitPicker.seed_of_life()]
	tree.append_array(TraitGenerator.generate(world_seed, planet, chemistry_id, biomes, sizes))
	tree.append_array(rare)
	tree.append(spark_of_mind(tree))
	return tree


## The Spark of Mind, after every tier 5 trait of tree: one of them is enough. It has no
## stats, upkeep or effects.
static func spark_of_mind(tree: Array) -> Dictionary:
	var top: Array[String] = []
	for entry: Dictionary in tree:
		if int(entry["tier"]) == TraitGenerator.TOP_TIER:
			top.append(entry["id"])
	return {
		"id": TraitCatalog.SPARK_ID,
		"name": TraitCatalog.SPARK_NAME,
		"description": SPARK_DESCRIPTION,
		"kind": "sense",
		"tier": TraitCatalog.SPARK_TIER,
		"after": top,
		"excludes": [],
		"requires": {},
		TraitCatalog.NEEDS_KIND: SPARK_NEEDS.duplicate(),
	}


## Up to RARE_BRANCHES lines of handwritten traits from pool, the traits that fit the
## planet: each a tier 3 trait drawn by the seed and one line of its parents, all with a
## needed region on the map. Parents and exclusions keep only the ids that are picked.
static func rarities(world_seed: int, pool: Array, map_biomes: Array) -> Array[Dictionary]:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "rarities"))
	var by_id := {}
	for entry: Dictionary in pool:
		by_id[entry["id"]] = entry
	var top_tier := top_tier_of(pool)
	var tops: Array = pool.filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == top_tier
	)
	var picked := {}
	var lines := 0
	while lines < RARE_BRANCHES and not tops.is_empty():
		var top: Dictionary = tops.pop_at(rng.next_int(tops.size()))
		var line := _line_down(top, by_id, map_biomes)
		for entry: Dictionary in line:
			picked[entry["id"]] = entry
		lines += 0 if line.is_empty() else 1
	var rare: Array[Dictionary] = []
	for entry: Dictionary in picked.values():
		rare.append(_as_rarity(entry, picked))
	rare.sort_custom(
		func(first: Dictionary, second: Dictionary) -> bool:
			return int(first["tier"]) < int(second["tier"])
	)
	return rare


## The highest tier of the pool's traits, at most TraitGenerator.TOP_TIER, so the Spark of
## Mind is never a rarity; 0 for a pool without such traits.
static func top_tier_of(pool: Array) -> int:
	var top := 0
	for entry: Dictionary in pool:
		var tier := int(entry["tier"])
		if tier <= TraitGenerator.TOP_TIER:
			top = maxi(top, tier)
	return top


## The biome ids of the map's regions, each once, in region order.
static func biomes_on(region_map: RefCounted) -> Array[String]:
	var biomes: Array[String] = []
	for region: Dictionary in region_map.regions:
		if not biomes.has(region["biome"]):
			biomes.append(region["biome"])
	return biomes


## entry and the first line of its parents in by_id down to tier 1, tier 1 first, or []
## when no such line has every needed region on the map.
static func _line_down(entry: Dictionary, by_id: Dictionary, map_biomes: Array) -> Array:
	var needed: Array = entry.get("needs_region", [])
	if (
		not needed.is_empty()
		and not needed.any(func(id: String) -> bool: return map_biomes.has(id))
	):
		return []
	if int(entry["tier"]) == 1:
		return [entry]
	for parent: String in entry["after"]:
		if by_id.has(parent):
			var line := _line_down(by_id[parent], by_id, map_biomes)
			if not line.is_empty():
				return line + [entry]
	return []


## A copy of entry marked RARE, with only the parents and exclusions in picked. A tier 1
## trait keeps the seed of life.
static func _as_rarity(entry: Dictionary, picked: Dictionary) -> Dictionary:
	var rare := entry.duplicate(true)
	rare[RARE] = true
	if int(entry["tier"]) > 1:
		rare["after"] = entry["after"].filter(func(id: String) -> bool: return picked.has(id))
	if entry.has("excludes"):
		rare["excludes"] = entry["excludes"].filter(func(id: String) -> bool: return picked.has(id))
	return rare
