extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Forms := preload("res://src/game/forms.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const PREDATOR := "test_stalker"
## Far below the food of FIT, so the room does not cap the births.
const SIZE := 1000
const FIT := 100
## Short lives, so a step holds generations enough for upkeep to show past the rounding.
const YEARS := 100
const LATER_STEP := 1


func test_a_fusion_needs_both_parents_and_says_after_both() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	assert_true(game.unlock("shell"), "shell")
	assert_eq(
		game.requirements("armored_eye")[0], {"text": "After both: Shell and Eye", "met": false}
	)
	assert_true(game.can_unlock("armored_eye") != "", "one parent is not enough")
	assert_true(not GameState.Mutation.candidates_of(game).has("armored_eye"), "no mutation yet")
	assert_true(game.unlock("eye"), "eye")
	assert_eq(
		game.requirements("armored_eye")[0], {"text": "After both: Shell and Eye", "met": true}
	)
	assert_true(GameState.Mutation.candidates_of(game).has("armored_eye"), "a mutation now")
	assert_true(game.unlock("armored_eye"), "both parents held")


func test_a_trait_that_is_not_a_fusion_needs_one_parent() -> void:
	var game := _game_with_tree()
	assert_eq(game.requirements("shell")[0], {"text": "After one of: Seed of Life", "met": true})


func test_a_reshape_drops_the_old_traits_stats_protection_and_points() -> void:
	var game := _game_with_tree()
	var region_id := _region_away_from_home(game)
	game.predators = {game.start_region: {"kind": PREDATOR, "count": 3}}
	game.predator_kinds = {PREDATOR: {"id": PREDATOR, "protected_by": []}}
	var stat: String = TraitStats.ids()[0]
	var bare_share: int = game.predator_share(game.start_region)
	var bare_stat: int = TraitStats.of(game.species_traits())[stat]
	game.evolution_points = 100
	assert_true(game.unlock("shell"), "shell")
	assert_eq(TraitStats.of(game.species_traits())[stat], bare_stat + 3)
	assert_eq(TraitEffects.points(game.species_traits()), 2)
	assert_true(game.predator_share(game.start_region) < bare_share, "the shell protects")
	assert_true(game.is_open(region_id), "the shell opens the land")
	assert_true(game.unlock("plates"), "plates reshape the shell")
	assert_eq(game.reshaped_by("shell"), "plates")
	assert_eq(game.reshaped_by("plates"), "")
	assert_eq(game.active_ids(), ["seed", "plates"] as Array[String])
	assert_eq(TraitStats.of(game.species_traits())[stat], bare_stat)
	assert_eq(TraitEffects.points(game.species_traits()), 0)
	assert_eq(game.predator_share(game.start_region), bare_share)
	assert_true(game.is_open(region_id), "the land the shell opened stays open")


func test_a_grow_step_keeps_the_parent_active() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	game.unlock("spikes")
	assert_eq(game.reshaped_by("shell"), "")
	assert_eq(game.active_ids(), ["seed", "shell", "spikes"] as Array[String])


func test_a_reshaped_away_trait_still_unlocks_its_children_and_counts_for_cost() -> void:
	var game := _game_with_tree()
	game.evolution_points = 1000
	for id: String in ["shell", "plates", "eye", "fins"]:
		assert_true(game.unlock(id), id)
	assert_eq(game.requirements("spikes")[0], {"text": "After one of: Shell", "met": true})
	assert_eq(game.can_unlock("spikes"), "")
	# Shell, Eye and Fins are three tier 1 traits held, so the next one costs a step more.
	assert_eq(game.cost("gills"), GameState.TIER_COSTS[1] + GameState.TIER_STEP_COSTS[1])


func test_upkeep_is_the_sum_over_the_active_traits() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	assert_eq(game.upkeep(), 1)
	game.unlock("spikes")
	assert_eq(game.upkeep(), 3)
	game.unlock("plates")
	assert_eq(game.upkeep(), 2 + 4, "the reshaped shell pays no upkeep")


func test_upkeep_lowers_growth_by_the_formula() -> void:
	var births: Array[int] = []
	for upkeep: int in [0, 4, 10]:
		var factor := 100.0 / (100 + Forms.UPKEEP_GROWTH_PERCENT * upkeep)
		var growth := GameState.GROWTH_PERCENT_AT_FULL_FIT * FIT / float(GameState.FIT_MAX)
		var room := PopulationScale.round_down(GameState.food(FIT) - SIZE)
		var generations := Lifespan.generations(
			GameState.SKIP_YEARS / float(GameState.SKIP_STEPS), YEARS
		)
		var expected := Lifespan.change(
			SIZE, growth * factor - GameState.LOSS_PERCENT, room, generations, 0, 0
		)
		var change := GameState._renewal(SIZE, FIT, 100, YEARS, LATER_STEP, 0, upkeep)
		assert_eq(change, expected, "upkeep %d" % upkeep)
		births.append(change["births"])
	assert_true(births[0] > births[1] and births[1] > births[2], str(births))
	assert_eq(Forms.growth_factor(4), 100.0 / (100 + 4 * Forms.UPKEEP_GROWTH_PERCENT))


func test_a_population_and_a_rival_with_upkeep_grow_less() -> void:
	var game := _game_with_tree()
	var region_id: int = game.start_region
	# A rival grows by its trait ids, as RivalTurn passes them.
	var light: Dictionary = game._next_size(region_id, SIZE, FIT, ["seed"], {}, LATER_STEP, 10000)
	var heavy: Dictionary = game._next_size(
		region_id, SIZE, FIT, ["seed", "shell", "spikes"], {}, LATER_STEP, 10000
	)
	assert_true(heavy["births"] < light["births"], "%s < %s" % [heavy, light])


func test_a_rival_takes_a_fusion_only_after_both_parents() -> void:
	var game := _game_with_tree()
	var one: Array[String] = ["seed", "shell"]
	assert_true(not RivalGenerator._next_traits(game.tree, one).has("armored_eye"), "one parent")
	var both: Array[String] = ["seed", "shell", "eye"]
	assert_true(RivalGenerator._next_traits(game.tree, both).has("armored_eye"), "both parents")


func test_a_rivals_reshaped_away_trait_does_not_act() -> void:
	var game := _game_with_tree()
	var rival := {"name": "Test", "traits": ["seed", "shell", "plates"], "home": 0}
	rival["populations"] = {}
	game.rivals = [rival] as Array[Dictionary]
	var ids: Array = game.rival_traits(0).map(func(entry: Dictionary) -> String: return entry["id"])
	assert_eq(ids, ["seed", "plates"])


func test_the_tier_four_five_and_six_costs_and_steps() -> void:
	assert_eq(GameState.TIER_COSTS, {1: 5, 2: 10, 3: 20, 4: 35, 5: 60, 6: 100})
	assert_eq(GameState.TIER_STEP_COSTS, {1: 2, 2: 4, 3: 8, 4: 14, 5: 24, 6: 0})
	assert_eq(GameState.START_POINTS, GameState.TIER_COSTS[1])
	var game := _game_with_tree()
	var high: Array = []
	for tier: int in [4, 4, 4, 4, 5, 6]:
		var id := "high_%d" % high.size()
		high.append(id)
		game.tree.append({"id": id, "name": id, "tier": tier, "after": ["seed"], "requires": {}})
	assert_eq(game.cost("high_0"), 35)
	assert_eq(game.cost("high_4"), 60)
	assert_eq(game.cost("high_5"), 100)
	for id: String in ["high_0", "high_1", "high_2"]:
		game.unlocked.append(id)
	assert_eq(game.cost("high_3"), 35 + 14)


func test_the_catalog_takes_a_fusion_and_a_reshape() -> void:
	assert_eq(_catalog_errors({}, {}), [] as Array[String])


func test_the_catalog_rejects_a_fusion_with_one_parent() -> void:
	var errors := _catalog_errors({"after": ["shell"]}, {})
	assert_eq(errors, ["armored_eye: a fusion needs exactly 2 parents"] as Array[String])


func test_the_catalog_rejects_a_fusion_of_two_parents_of_one_kind() -> void:
	var errors := _catalog_errors({"after": ["shell", "plates"]}, {})
	assert_eq(errors, ["armored_eye: a fusion needs parents of different kinds"] as Array[String])


func test_the_catalog_rejects_a_fusion_of_another_kind_than_its_first_parent() -> void:
	var errors := _catalog_errors({"kind": "sense"}, {})
	var expected: Array[String] = ["armored_eye: a fusion has the kind of its first parent, body"]
	assert_eq(errors, expected)


func test_the_catalog_rejects_a_reshape_of_a_trait_that_is_not_a_parent() -> void:
	var errors := _catalog_errors({}, {"reshapes": "eye"})
	assert_eq(errors, ["plates: a reshape step must reshape one of its parents"] as Array[String])


func test_the_catalog_rejects_reshapes_on_a_grow_step_and_a_bad_step_or_upkeep() -> void:
	var grow := _catalog_errors({}, {"step": "grow"})
	assert_eq(grow, ["plates: only a reshape step reshapes a trait"] as Array[String])
	var bad := _catalog_errors({}, {"step": "melt", "upkeep": -1})
	assert_eq(bad.size(), 3, str(bad))
	assert_true(bad[0].contains("step must be one of"), bad[0])
	assert_true(bad[2].contains("upkeep must be a whole number"), bad[2])


func _catalog_errors(fusion_fields: Dictionary, reshape_fields: Dictionary) -> Array[String]:
	return TraitCatalog.from_data(_catalog_tree(fusion_fields, reshape_fields)).errors


## A catalog with a fusion of a body and a sense trait, and a reshape of the shell, each
## changed by its fields.
func _catalog_tree(fusion_fields: Dictionary, reshape_fields: Dictionary) -> Array:
	var tree: Array = [
		_catalog_entry({"id": "seed", "kind": "origin", "tier": 0}),
		_catalog_entry({"id": "shell", "kind": "body", "tier": 1, "after": ["seed"]}),
		_catalog_entry({"id": "eye", "kind": "sense", "tier": 1, "after": ["seed"]}),
		_catalog_entry(
			{
				"id": "plates",
				"kind": "body",
				"tier": 2,
				"after": ["shell"],
				"step": "reshape",
				"reshapes": "shell",
				"upkeep": 2.0,
			}
		),
		_catalog_entry(
			{
				"id": "armored_eye",
				"kind": "body",
				"tier": 3,
				"after": ["shell", "eye"],
				"fusion": true,
			}
		),
	]
	tree[3].merge(reshape_fields, true)
	tree[4].merge(fusion_fields, true)
	return tree


func _catalog_entry(fields: Dictionary) -> Dictionary:
	return fields.merged({"name": fields["id"], "description": "A made-up trait.", "requires": {}})


## A handmade tree: Shell opens the first biome away from home, protects against PREDATOR
## and gives points; Plates reshape it, Spikes grow on it, and Armored Eye fuses it with Eye.
func _game_with_tree() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
	var stat: String = TraitStats.ids()[0]
	var away: String = game.region_map.regions[_region_away_from_home(game)]["biome"]
	game.tree = [
		{"id": "seed", "name": "Seed of Life", "tier": 0, "requires": {}},
		{
			"id": "shell",
			"name": "Shell",
			"kind": "body",
			"tier": 1,
			"after": ["seed"],
			"requires": {},
			"stats": {stat: 3},
			"opens": [away],
			"protects": [PREDATOR],
			"ep": 2,
			"upkeep": 1,
		},
		{"id": "eye", "name": "Eye", "kind": "sense", "tier": 1, "after": ["seed"], "requires": {}},
		{
			"id": "fins",
			"name": "Fins",
			"kind": "body",
			"tier": 1,
			"after": ["seed"],
			"requires": {}
		},
		{
			"id": "gills",
			"name": "Gills",
			"kind": "body",
			"tier": 1,
			"after": ["seed"],
			"requires": {}
		},
		{
			"id": "plates",
			"name": "Plates",
			"kind": "body",
			"tier": 2,
			"after": ["shell"],
			"requires": {},
			"step": "reshape",
			"reshapes": "shell",
			"upkeep": 4,
		},
		{
			"id": "spikes",
			"name": "Spikes",
			"kind": "body",
			"tier": 2,
			"after": ["shell"],
			"requires": {},
			"upkeep": 2,
		},
		{
			"id": "armored_eye",
			"name": "Armored Eye",
			"kind": "body",
			"tier": 2,
			"after": ["shell", "eye"],
			"requires": {},
			"fusion": true,
		},
	]
	game.unlocked = ["seed"] as Array[String]
	game.starting_count = 1
	game.opened_by = {}
	game.predators = {}
	game.populations = {game.start_region: 10}
	return game


func _region_away_from_home(game: RefCounted) -> int:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			return region["id"]
	return -1
