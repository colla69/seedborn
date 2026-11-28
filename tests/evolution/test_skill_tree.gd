extends "res://tests/test_case.gd"

const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED_COUNT := 1000
const MIN_TREE_SIZE := 12
const TOP_TIER := 3


func test_every_game_has_a_big_tree_with_a_top_tier_and_an_exclusive_pair() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
			var tree := SkillTree.build(planet, chemistry_id)
			var label := "seed %d mild %s %s" % [world_seed, mild, chemistry_id]
			assert_true(tree.size() >= MIN_TREE_SIZE, "%s: %d traits" % [label, tree.size()])
			assert_true(_tiers(tree).has(TOP_TIER), "%s: no tier %d" % [label, TOP_TIER])
			assert_true(_has_exclusive_pair(tree), "%s: no exclusive pair" % label)


func test_starting_traits_are_tier_one_traits_of_the_tree() -> void:
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
			var tree := SkillTree.build(planet, chemistry_id)
			for entry: Dictionary in TraitPicker.starting_traits(world_seed, planet, chemistry_id):
				var label := "seed %d mild %s: %s" % [world_seed, mild, entry["id"]]
				assert_eq(int(entry["tier"]), 1, label)
				assert_true(tree.has(entry), "%s is not in the tree" % label)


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
