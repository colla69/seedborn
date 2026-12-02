extends "res://tests/test_case.gd"

const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const SEED_COUNT := 1000
const MIN_TREE_SIZE := 12
const TOP_TIER := 3


func test_every_game_has_a_big_tree_with_a_top_tier_and_an_exclusive_pair() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var tree := _game_tree(world_seed, mild)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_true(tree.size() >= MIN_TREE_SIZE, "%s: %d traits" % [label, tree.size()])
			assert_true(_tiers(tree).has(TOP_TIER), "%s: no tier %d" % [label, TOP_TIER])
			assert_true(_has_exclusive_pair(tree), "%s: no exclusive pair" % label)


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
			var biomes := _biomes_on(RegionMap.generate(world_seed, planet))
			var tree := _game_tree(world_seed, mild)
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


func test_a_trait_needs_one_reached_parent() -> void:
	# The planet forbids "fins", so "dart" lost its only parent, and "sprint" with it.
	# "leap" still has "legs", one of its two parents.
	var possible: Array = [
		_node("legs", 1, []),
		_node("leap", 2, ["fins", "legs"]),
		_node("dart", 2, ["fins"]),
		_node("sprint", 3, ["dart"]),
		_node("bound", 3, ["leap"]),
	]
	assert_eq(_ids(SkillTree.reachable(possible)), ["legs", "leap", "bound"])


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


func test_branches_that_stop_below_the_top_tier_are_dropped() -> void:
	# "eyes" and "claws" have no child. "shell" only leads to "spikes", which has no child,
	# so "shell" goes once "spikes" is gone.
	var tree: Array = [
		_node("legs", 1, []),
		_node("eyes", 1, []),
		_node("shell", 1, []),
		_node("leap", 2, ["legs"]),
		_node("claws", 2, ["legs"]),
		_node("spikes", 2, ["shell"]),
		_node("bound", 3, ["leap"]),
	]
	assert_eq(_ids(SkillTree.from_possible(tree, {})), ["legs", "leap", "bound"])


func test_a_trait_with_a_child_on_a_skipped_tier_stays() -> void:
	var tree: Array = [_node("eyes", 1, []), _node("glide", 3, ["eyes"])]
	assert_eq(_ids(SkillTree.from_possible(tree, {})), ["eyes", "glide"])


func test_a_trait_fits_a_map_with_one_of_its_biomes() -> void:
	var biomes := {"plains": true, "shallows": true}
	assert_true(SkillTree.fits_map({"id": "legs"}, biomes), "no needs_region")
	assert_true(
		SkillTree.fits_map({"id": "gills", "needs_region": ["open_sea", "shallows"]}, biomes),
		"one of two biomes on the map"
	)
	assert_true(
		not SkillTree.fits_map({"id": "abyss", "needs_region": ["open_sea"]}, biomes),
		"its only biome is not on the map"
	)


func _game_tree(world_seed: int, mild: bool) -> Array:
	var planet := PlanetGenerator.generate(world_seed, mild)
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	return SkillTree.build(planet, chemistry_id, RegionMap.generate(world_seed, planet))


func _reaches_top_tier(entry: Dictionary, tree: Array) -> bool:
	if int(entry["tier"]) == TOP_TIER:
		return true
	return tree.any(
		func(child: Dictionary) -> bool:
			return child.get("after", []).has(entry["id"]) and _reaches_top_tier(child, tree)
	)


func _has_child(entry: Dictionary, tree: Array) -> bool:
	return tree.any(func(child: Dictionary) -> bool: return child.get("after", []).has(entry["id"]))


func _biomes_on(map: RefCounted) -> Dictionary:
	var biomes := {}
	for region: Dictionary in map.regions:
		biomes[region["biome"]] = true
	return biomes


func _node(id: String, tier: int, after: Array) -> Dictionary:
	return {"id": id, "tier": tier, "after": after}


func _has_exclusive_pair(tree: Array) -> bool:
	var ids := _ids(tree)
	for entry: Dictionary in tree:
		for other: String in entry.get("excludes", []):
			if ids.has(other):
				return true
	return false


func _tiers(tree: Array) -> Array:
	return tree.map(func(entry: Dictionary) -> int: return int(entry["tier"]))


func _ids(traits: Array) -> Array:
	return traits.map(func(entry: Dictionary) -> String: return entry["id"])
