extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")

const NEVER_MET := {"light": {"min": 5}}


func test_unknown_trait_cannot_be_unlocked() -> void:
	var game := _game_with_tree()
	assert_eq(game.can_unlock("moon_wings"), "This trait is not in this world's skill tree.")


func test_unlocked_trait_cannot_be_unlocked_again() -> void:
	var game := _game_with_tree()
	assert_eq(game.can_unlock("root"), "Root is already unlocked.")


func test_trait_without_an_unlocked_parent_names_the_parents() -> void:
	var game := _game_with_tree()
	assert_eq(game.can_unlock("grandchild"), "After one of: Child, Rival A")


func test_trait_needs_the_population_in_one_of_its_biomes() -> void:
	var game := _game_with_tree()
	game.evolution_points = 10
	game.populations = {_region_away_from_home(game): 10}
	assert_eq(game.can_unlock("picky"), "Live in a region of: %s" % _biome_name(game))
	game.populations = {0: 10}
	assert_eq(game.can_unlock("picky"), "")


func test_trait_without_enough_points_says_what_it_costs() -> void:
	var game := _game_with_tree()
	game.evolution_points = 7
	assert_eq(game.can_unlock("child"), "Costs 10 evolution points (you have 7)")


func test_requirements_list_parents_region_and_cost_when_all_three_fail() -> void:
	var game := _game_with_tree()
	game.populations = {}
	game.evolution_points = 7
	assert_eq(
		game.requirements("picky_grandchild"),
		[
			{"text": "After one of: Child, Rival A", "met": false},
			{"text": "Live in a region of: %s" % _biome_name(game), "met": false},
			{"text": "Costs 20 evolution points (you have 7)", "met": false, "points": true},
		]
	)


func test_requirements_mark_the_met_ones() -> void:
	var game := _game_with_tree()
	game.evolution_points = 7
	assert_eq(
		game.requirements("picky"),
		[
			{"text": "After one of: Root", "met": true},
			{"text": "Live in a region of: %s" % _biome_name(game), "met": true},
			{"text": "Costs 10 evolution points (you have 7)", "met": false, "points": true},
		]
	)


func test_requirements_of_a_closed_trait_are_only_the_closed_line() -> void:
	var game := _game_with_tree()
	game.evolution_points = 1000
	assert_true(game.unlock("rival_a"), "rival_a")
	assert_eq(game.requirements("rival_b"), [{"text": "Closed by Rival A", "met": false}])


func test_traits_evolvable_in_a_biome_skip_the_closed_and_the_unlocked() -> void:
	var game := _game_with_tree()
	var home_biome: String = game.region_map.regions[0]["biome"]
	assert_eq(game.traits_evolvable_in(home_biome), ["Picky", "Picky Grandchild"] as Array[String])
	game.evolution_points = 1000
	assert_true(game.unlock("picky"), "picky")
	assert_eq(game.traits_evolvable_in(home_biome), ["Picky Grandchild"] as Array[String])
	assert_eq(game.traits_evolvable_in("no_such_biome"), [] as Array[String])


func test_unlock_pays_the_cost_and_adds_the_trait() -> void:
	var game := _game_with_tree()
	game.evolution_points = 12
	assert_eq(game.cost("child"), 10)
	assert_true(game.unlock("child"), "child")
	assert_eq(game.unlocked, ["never", "root", "child"] as Array[String])
	assert_eq(game.evolution_points, 2)


func test_unlock_that_is_not_allowed_changes_nothing() -> void:
	var game := _game_with_tree()
	game.evolution_points = 9
	assert_true(not game.unlock("child"), "one point short")
	assert_eq(game.unlocked, ["never", "root"] as Array[String])
	assert_eq(game.evolution_points, 9)


func test_tier_costs_before_any_unlock() -> void:
	var game := _game_with_tree()
	assert_eq(game.cost("other_root"), 5)
	assert_eq(game.cost("child"), 10)
	assert_eq(game.cost("grandchild"), 20)


func test_unlocking_a_trait_that_raises_a_stat_raises_fit() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	var before: int = game.fit(0)
	game.unlock("child")
	assert_true(game.fit(0) > before, "fertility +2: %d → %d" % [before, game.fit(0)])


func test_excluded_trait_can_never_be_unlocked() -> void:
	var game := _game_with_tree()
	game.evolution_points = 1000
	assert_true(game.unlock("rival_a"), "rival_a")
	assert_eq(game.can_unlock("rival_b"), "Closed by Rival A")
	game.unlock("child")
	game.unlock("grandchild")
	game.end_turn()
	assert_true(not game.unlock("rival_b"), "rival_b stays closed")
	assert_true(not game.unlocked.has("rival_b"), "rival_b")


func test_new_game_holds_only_the_seed_of_life_in_one_region() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		var label := "seed %d" % seed_value
		assert_eq(game.unlocked, ["seed_of_life"] as Array[String], label)
		assert_eq(game.starting_count, 1, label)
		assert_eq(game.populations.size(), 1, label)


func test_the_first_turn_can_unlock_any_tier_one_trait() -> void:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, false, false)
		var open: Array[String] = []
		for entry: Dictionary in game.tree:
			if int(entry["tier"]) != 1:
				continue
			if game.node_state(entry["id"]) != GameState.NodeState.NEEDS_REGION:
				assert_eq(
					game.can_unlock(entry["id"]), "", "seed %d: %s" % [seed_value, entry["id"]]
				)
				open.append(entry["id"])
		assert_true(not open.is_empty(), "seed %d: no tier 1 trait to choose" % seed_value)
		assert_true(game.unlock(open[0]), "seed %d: %s" % [seed_value, open[0]])
		assert_eq(game.turn, 1, "seed %d" % seed_value)


func test_same_seed_and_same_unlocks_stay_equal() -> void:
	# Old tree: goes with its code
	var first := GameState.new_game(7, false, false)
	# Old tree: goes with its code
	var second := GameState.new_game(7, false, false)
	var choice := _first_lockable_tier_one(first)
	assert_true(choice != "", "seed 7 has a tier 1 trait left")
	for game: RefCounted in [first, second]:
		game.evolution_points = 20
		assert_true(game.unlock(choice), choice)
	for _turn: int in 10:
		first.end_turn()
		second.end_turn()
	assert_eq(first.unlocked, second.unlocked)
	assert_eq(first.evolution_points, second.evolution_points)
	assert_eq(first.populations, second.populations)


func test_node_state_tells_each_state_apart() -> void:
	var game := _game_with_tree()
	game.evolution_points = 10
	game.populations = {_region_away_from_home(game): 10}
	assert_eq(game.node_state("root"), GameState.NodeState.UNLOCKED)
	assert_eq(game.node_state("child"), GameState.NodeState.CAN_UNLOCK)
	assert_eq(game.node_state("grandchild"), GameState.NodeState.LOCKED)
	assert_eq(game.node_state("picky"), GameState.NodeState.NEEDS_REGION)
	assert_true(game.unlock("rival_a"), "rival_a")
	assert_eq(game.node_state("rival_b"), GameState.NodeState.CLOSED)


# node_state() repeats the rules of can_unlock() without their texts, for speed: this keeps
# the tree's gold cards and the Evolve badge in step when a rule changes in one place only.
func test_the_tree_offers_a_trait_exactly_when_it_can_be_unlocked() -> void:
	for seed_value: int in 4:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, false, false)
		for _turn: int in 6:
			var points: int = game.evolution_points
			for given: int in [0, 999]:
				game.evolution_points = given
				for entry: Dictionary in game.tree:
					var id: String = entry["id"]
					var offered: bool = game.node_state(id) == GameState.NodeState.CAN_UNLOCK
					var label := (
						"seed %d, turn %d, %d points: %s" % [seed_value, game.turn, given, id]
					)
					assert_eq(offered, game.can_unlock(id) == "", label)
			game.evolution_points = 999
			_unlock_first_offered(game)
			game.evolution_points = points
			game.end_turn()


func test_closes_names_the_traits_an_unlock_closes() -> void:
	var game := _game_with_tree()
	assert_eq(game.closes("rival_a"), ["Rival B"] as Array[String])
	assert_eq(game.closes("child"), [] as Array[String])


func _unlock_first_offered(game: RefCounted) -> void:
	for entry: Dictionary in game.tree:
		if game.can_unlock(entry["id"]) == "":
			game.unlock(entry["id"])
			return


func _first_lockable_tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and not game.unlocked.has(entry["id"]):
			return entry["id"]
	return ""


## Starts with never (fits nowhere) and root (fits everywhere). picky lives in region 0's
## biome, rival_a and rival_b close each other.
func _game_with_tree() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
	var home_biome: String = game.region_map.regions[0]["biome"]
	game.tree = [
		{"id": "never", "name": "Never", "tier": 1, "requires": NEVER_MET},
		{"id": "root", "name": "Root", "tier": 1, "requires": {}},
		{"id": "other_root", "name": "Other Root", "tier": 1, "requires": {}},
		{
			"id": "child",
			"name": "Child",
			"tier": 2,
			"after": ["root"],
			"requires": {},
			"stats": {"fertility": 2}
		},
		{
			"id": "rival_a",
			"name": "Rival A",
			"tier": 2,
			"after": ["root"],
			"excludes": ["rival_b"],
			"requires": {}
		},
		{
			"id": "rival_b",
			"name": "Rival B",
			"tier": 2,
			"after": ["root"],
			"excludes": ["rival_a"],
			"requires": {}
		},
		{
			"id": "picky",
			"name": "Picky",
			"tier": 2,
			"after": ["root"],
			"needs_region": [home_biome],
			"requires": {}
		},
		{
			"id": "grandchild",
			"name": "Grandchild",
			"tier": 3,
			"after": ["child", "rival_a", "not_in_this_tree"],
			"requires": {}
		},
		{
			"id": "picky_grandchild",
			"name": "Picky Grandchild",
			"tier": 3,
			"after": ["child", "rival_a"],
			"needs_region": [home_biome],
			"requires": {}
		},
	]
	game.unlocked = ["never", "root"] as Array[String]
	game.starting_count = 2
	game.populations = {0: 10}
	game.evolution_points = 0
	return game


## A region whose biome is not that of region 0.
func _region_away_from_home(game: RefCounted) -> int:
	var home_biome: String = game.region_map.regions[0]["biome"]
	for region_id: int in game.region_map.regions.size():
		if game.region_map.regions[region_id]["biome"] != home_biome:
			return region_id
	return -1


func _biome_name(game: RefCounted) -> String:
	var home_biome: String = game.region_map.regions[0]["biome"]
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		if biome["id"] == home_biome:
			return biome["name"]
	return ""
