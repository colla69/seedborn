extends "res://tests/test_case.gd"

const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## Each seed makes a 2,560-hex map, so the seeds are few.
const SEED_COUNT := 15
const TRAIT_COUNT := 50
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
## The tier generated branches end at, while the generator makes three of the five tiers.
const BRANCH_TOP := TraitGenerator.BRANCH_TOP
const KINDS: Array[String] = ["body", "sense", "metabolism"]
const VARIETY_SEEDS := 40
const MAX_SHARED := 0.1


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
				"seed %d mild %s: no tier 1 sense leads to tier %d" % [world_seed, mild, BRANCH_TOP]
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
				if int(entry["tier"]) < BRANCH_TOP:
					assert_true(
						_has_child(entry, tree),
						"seed %d mild %s: %s has no child" % [world_seed, mild, entry["id"]]
					)


func test_the_same_seed_gives_the_same_tree() -> void:
	for world_seed: int in [0, 7, 42]:
		assert_eq(_game_tree(world_seed, false), _game_tree(world_seed, false), str(world_seed))
	assert_true(_game_tree(7, false) != _game_tree(8, false), "seeds 7 and 8 gave one tree")


## Over every pair of VARIETY_SEEDS games, two share less than MAX_SHARED of their traits
## on average, and no trait but the seed of life is in every game. Single pairs share more
## (up to a third on 6 Dec 2026): the word lists give only so many part and material pairs.
func test_two_games_share_few_traits() -> void:
	var trees: Array[Dictionary] = []
	var counts := {}
	for world_seed: int in VARIETY_SEEDS:
		var ids := {}
		for entry: Dictionary in _game_tree(world_seed, world_seed % 2 == 0).slice(1):
			ids[entry["id"]] = true
			counts[entry["id"]] = counts.get(entry["id"], 0) + 1
		trees.append(ids)
	var shared := 0
	var pairs := 0
	for first: int in trees.size():
		for second: int in range(first + 1, trees.size()):
			pairs += 1
			for id: String in trees[first]:
				shared += 1 if trees[second].has(id) else 0
	var share := shared / float(pairs * (TRAIT_COUNT - 1))
	assert_true(share < MAX_SHARED, "two games share %.1f%% of their traits" % (share * 100))
	for id: String in counts:
		assert_true(counts[id] < VARIETY_SEEDS, "%s is in every game" % id)


func test_some_games_mix_in_handwritten_rarities_that_are_marked() -> void:
	var handwritten := {}
	for entry: Dictionary in TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH).traits:
		handwritten[entry["id"]] = true
	var seen := {}
	for world_seed: int in VARIETY_SEEDS:
		for entry: Dictionary in _game_tree(world_seed, world_seed % 2 == 0).slice(1):
			var is_handwritten: bool = handwritten.has(entry["id"])
			assert_eq(entry.get(SkillTree.RARE, false), is_handwritten, entry["id"])
			if is_handwritten:
				seen[entry["id"]] = true
	assert_true(
		seen.size() > SkillTree.RARE_BRANCHES * BRANCH_TOP, "rarities: %s" % str(seen.keys())
	)


func test_a_rarity_added_only_in_data_shows_up_in_some_games() -> void:
	var made_up: Array = [
		_made_up_trait("test_moss_pads", 1, ["seed_of_life"]),
		_made_up_trait("test_moss_coat", 2, ["test_moss_pads"]),
		_made_up_trait("test_moss_crown", 3, ["test_moss_coat"]),
	]
	var games := 0
	for world_seed: int in VARIETY_SEEDS:
		var planet := PlanetGenerator.generate(world_seed, true)
		var map := RegionMap.generate(world_seed, planet)
		var pool: Array = TraitPicker.possible_traits(planet, "carbon") + made_up
		var rare := SkillTree.rarities(world_seed, pool, SkillTree.biomes_on(map))
		if _ids(rare).has("test_moss_crown"):
			games += 1
			assert_true(_ids(rare).has("test_moss_pads"), str(world_seed))
	assert_true(games > 0, "the made-up rarity is in no game")


func test_the_rarities_start_at_the_highest_tier_of_evolution_in_the_pool() -> void:
	var pool: Array = [
		_made_up_trait("test_low", 3, []),
		_made_up_trait("test_high", TraitGenerator.TOP_TIER, []),
		_made_up_trait("test_spark", TraitCatalog.SPARK_TIER, []),
	]
	assert_eq(TraitGenerator.TOP_TIER, 5)
	assert_eq(SkillTree.top_tier_of(pool), TraitGenerator.TOP_TIER)
	assert_eq(SkillTree.top_tier_of(pool.slice(0, 1)), 3)


func _made_up_trait(id: String, tier: int, after: Array) -> Dictionary:
	return {
		"id": id,
		"name": id,
		"description": "A made-up trait.",
		"kind": "body",
		"tier": tier,
		"after": after,
		"requires": {},
	}


func _game_tree(world_seed: int, mild: bool) -> Array:
	var planet := PlanetGenerator.generate(world_seed, mild)
	return SkillTree.build(world_seed, planet, RegionMap.generate(world_seed, planet))


func _reaches_top_tier(entry: Dictionary, tree: Array) -> bool:
	if int(entry["tier"]) == BRANCH_TOP:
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
