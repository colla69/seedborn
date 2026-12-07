extends "res://tests/test_case.gd"

const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const SEED_COUNT := 300
const TRAIT_COUNT := 50
const TOP_TIER := 3
const KINDS: Array[String] = ["body", "sense", "metabolism"]


func test_every_game_has_a_tree_of_fifty_traits_that_passes_the_catalog_checks() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var tree := _game_tree(world_seed, mild)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_eq(tree.size(), TRAIT_COUNT, label)
			assert_eq(TraitCatalog.from_data(tree).errors, [] as Array[String], label)
			for entry: Dictionary in tree.slice(1):
				assert_true(KINDS.has(entry["kind"]), "%s: %s" % [label, entry["id"]])


func test_every_game_has_an_exclusive_pair() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var tree := _game_tree(world_seed, mild)
			assert_true(_has_exclusive_pair(tree), "seed %d mild %s" % [world_seed, mild])


func test_every_biome_on_the_map_has_a_tier_one_trait_that_opens_it() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var map := RegionMap.generate(world_seed, planet)
			var tree := SkillTree.build(world_seed, planet, map)
			for biome: String in SkillTree.biomes_on(map):
				assert_true(
					_tier_one_opens(tree, biome),
					"seed %d mild %s: nothing opens %s" % [world_seed, mild, biome]
				)


func test_every_game_has_a_tier_one_sense_with_a_chain_to_the_top_tier() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var tree := _game_tree(world_seed, mild)
			var senses := tree.filter(
				func(entry: Dictionary) -> bool:
					return int(entry["tier"]) == 1 and entry["kind"] == "sense"
			)
			assert_true(
				senses.any(func(entry: Dictionary) -> bool: return _reaches_top_tier(entry, tree)),
				"seed %d mild %s: no tier 1 sense leads to tier %d" % [world_seed, mild, TOP_TIER]
			)


func test_every_trait_of_a_game_tree_can_be_reached() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var map := RegionMap.generate(world_seed, planet)
			var biomes := SkillTree.biomes_on(map)
			var tree := SkillTree.build(world_seed, planet, map)
			var ids := _ids(tree)
			for entry: Dictionary in tree:
				var label := "seed %d mild %s: %s" % [world_seed, mild, entry["id"]]
				var needed: Array = entry.get("needs_region", [])
				assert_true(
					(
						needed.is_empty()
						or needed.any(func(id: String) -> bool: return biomes.has(id))
					),
					"%s needs a region that is not on the map" % label
				)
				var parents: Array = entry.get("after", [])
				assert_true(
					parents.is_empty() or parents.any(func(id: String) -> bool: return ids.has(id)),
					"%s has no parent in the tree" % label
				)


func test_the_seed_of_life_is_the_root_of_every_tree() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var tree := _game_tree(world_seed, mild)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_eq(_ids(TraitPicker.starting_traits(tree)), ["seed_of_life"], label)
			for entry: Dictionary in tree:
				if int(entry["tier"]) == 1:
					assert_eq(entry["after"], ["seed_of_life"], "%s: %s" % [label, entry["id"]])


func test_every_tier_one_and_tier_two_trait_of_a_game_tree_has_a_child() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var tree := _game_tree(world_seed, mild)
			for entry: Dictionary in tree:
				if int(entry["tier"]) < TOP_TIER:
					assert_true(
						_has_child(entry, tree),
						"seed %d mild %s: %s has no child" % [world_seed, mild, entry["id"]]
					)


func test_the_same_seed_gives_the_same_tree() -> void:
	for world_seed: int in [0, 7, 42]:
		assert_eq(_game_tree(world_seed, false), _game_tree(world_seed, false), str(world_seed))
	assert_true(_game_tree(7, false) != _game_tree(8, false), "seeds 7 and 8 gave one tree")


func _game_tree(world_seed: int, mild: bool) -> Array:
	var planet := PlanetGenerator.generate(world_seed, mild)
	return SkillTree.build(world_seed, planet, RegionMap.generate(world_seed, planet))


func _reaches_top_tier(entry: Dictionary, tree: Array) -> bool:
	if int(entry["tier"]) == TOP_TIER:
		return true
	return tree.any(
		func(child: Dictionary) -> bool:
			return child.get("after", []).has(entry["id"]) and _reaches_top_tier(child, tree)
	)


func _tier_one_opens(tree: Array, biome: String) -> bool:
	return tree.any(
		func(entry: Dictionary) -> bool:
			return int(entry["tier"]) == 1 and entry.get("opens", []).has(biome)
	)


func _has_child(entry: Dictionary, tree: Array) -> bool:
	return tree.any(func(child: Dictionary) -> bool: return child.get("after", []).has(entry["id"]))


func _has_exclusive_pair(tree: Array) -> bool:
	var ids := _ids(tree)
	for entry: Dictionary in tree:
		for other: String in entry.get("excludes", []):
			if ids.has(other):
				return true
	return false


func _ids(traits: Array) -> Array:
	return traits.map(func(entry: Dictionary) -> String: return entry["id"])
