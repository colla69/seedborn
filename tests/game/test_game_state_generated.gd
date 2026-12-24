## A generated trait's effects, "opens", "protects" and "ep", work like the handwritten
## links in data/biomes.json and data/predators.json.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const EnemyFacts := preload("res://src/story/enemy_facts.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")

const MADE_UP_ID := "test_fins_1"
const MADE_UP_EP := 3


func test_a_generated_trait_opens_its_biome() -> void:
	var game := _game()
	var neighbor := BoxedIn.foreign_neighbor(game, game.start_region)
	var biome: String = game.region_map.regions[neighbor]["biome"]
	game.opened_by[biome] = []
	game.tree.append(_made_up({"opens": [biome]}))
	assert_true(not game.is_open(neighbor), "closed before the trait")
	assert_true(game.opens_ground(MADE_UP_ID).has(game.biome_name(biome)), biome)
	assert_eq(game.openers_of(neighbor), ["Test Fins"])
	assert_true(game.unlock(MADE_UP_ID), "unlock")
	assert_true(game.is_open(neighbor), "open after the trait")


func test_a_generated_trait_protects_from_its_predator() -> void:
	var game := _game()
	var region: int = game.predators.keys()[0]
	var kind: String = game.predators[region]["kind"]
	game.predator_kinds[kind]["protected_by"] = []
	game.predators[region]["count"] = 10
	game.tree.append(_made_up({"protects": [kind]}))
	var before: int = game.predator_share(region)
	assert_eq(game.protections_against(region), ["Test Fins"])
	assert_true(game.unlock(MADE_UP_ID), "unlock")
	assert_true(game.predator_share(region) < before, "eats as much as before")


func test_a_generated_trait_gives_its_ep_each_turn() -> void:
	var game := _game()
	game.tree.append(_made_up({"ep": MADE_UP_EP}))
	assert_true(game.unlock(MADE_UP_ID), "unlock")
	game.end_turn()
	assert_eq(game.last_trait_points, MADE_UP_EP)
	var before: int = game.evolution_points
	game.end_turn()
	var gained: int = game.evolution_points - before
	var others: int = (
		game.last_base_points
		+ game.last_pressure_points
		+ game.last_survival_points
		+ game.last_record_points
	)
	assert_eq(gained, others + MADE_UP_EP)


func test_the_way_out_hint_names_a_generated_opener() -> void:
	# The hint shows only while every neighbour is closed, so the home touches no home biome.
	var game := _game(BoxedIn.seeds(1)[0])
	var neighbor: int = game.region_map.regions[game.start_region]["neighbors"][0]
	game.opened_by = {}
	game.tree.append(_made_up({"opens": [game.region_map.regions[neighbor]["biome"]]}))
	assert_eq(TurnHint.way_out(game, game.start_region).get("id"), MADE_UP_ID)


func test_a_rival_with_a_generated_opener_may_enter_its_biome() -> void:
	var game := _game()
	var rival: Dictionary = game.rivals[0]
	var region := _neighbor_of_another_biome(game, rival["home"])
	game.opened_by = {}
	game.tree.append(_made_up({"opens": [game.region_map.regions[region]["biome"]]}))
	assert_true(not RivalTurn.is_open(game, 0, region), "open before the trait")
	rival["traits"].append(MADE_UP_ID)
	assert_true(RivalTurn.is_open(game, 0, region), "closed after the trait")


func test_rivals_get_a_generated_opener_of_their_home() -> void:
	var game := _game()
	var biomes: Array = game.region_map.regions.map(
		func(region: Dictionary) -> String: return region["biome"]
	)
	var tree: Array = game.tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 0)
	tree.append(_made_up({"opens": biomes}))
	var rivals := RivalGenerator.generate(42, tree, game.region_map, game.start_region, {})
	assert_true(not rivals.is_empty(), "no rivals")
	for rival: Dictionary in rivals:
		assert_true(rival["traits"].has(MADE_UP_ID), str(rival["traits"]))


func test_the_story_tells_a_predator_warded_off_by_a_generated_trait() -> void:
	var game := _game()
	var region: int = game.predators.keys()[0]
	var kind: String = game.predators[region]["kind"]
	game.predator_kinds[kind]["protected_by"] = []
	game.populations[region] = 10
	game.tree.append(_made_up({"protects": [kind]}))
	assert_true(not EnemyFacts.holds("predator_warded", game, region, {}, {}), "before")
	assert_true(game.unlock(MADE_UP_ID), "unlock")
	assert_true(EnemyFacts.holds("predator_warded", game, region, {}, {}), "after")


func _game(seed_value: int = 42) -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(seed_value, true, false)
	game.pending_choice = GameState.NO_CHOICE
	game.evolution_points = 100
	# Only the made-up trait, so no generated trait of the game opens or protects too.
	game.tree = game.tree.filter(func(entry: Dictionary) -> bool: return entry["tier"] == 0)
	return game


## A rival may always enter its home biome, so the test needs a neighbour of another one.
static func _neighbor_of_another_biome(game: RefCounted, home: int) -> int:
	var biome: String = game.region_map.regions[home]["biome"]
	for neighbor: int in game.region_map.regions[home]["neighbors"]:
		if game.region_map.regions[neighbor]["biome"] != biome:
			return neighbor
	return GameState.NO_REGION


static func _made_up(effects: Dictionary) -> Dictionary:
	var entry := {
		"id": MADE_UP_ID,
		"name": "Test Fins",
		"description": "Made-up fins for a test.",
		"kind": "body",
		"tier": 1,
		"after": ["seed_of_life"],
		"requires": {},
		"opens": [],
		"protects": [],
		"ep": 0,
	}
	entry.merge(effects, true)
	return entry
