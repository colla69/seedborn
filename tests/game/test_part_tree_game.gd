## A game on the parts of the animal, behind the Debug switch "Part trees": 60 turns on ten
## seeds, its rivals, and what a trait that takes the place of another does.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const RivalTrees := preload("res://src/game/rival_trees.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const GameReport := preload("res://src/game/game_report.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const Remedies := preload("res://src/game/remedies.gd")

const TURNS := 60
const PLAINS := "plains"
const DEEP_CAVES := "deep_caves"


func test_sixty_turns_on_ten_seeds_run_the_same_way_twice_and_rivals_grow() -> void:
	for seed_value: int in range(1, 11):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, true)
		assert_true(ThreeTreeGame.has_parts(game.three), "seed %d on parts" % seed_value)
		var start: Array[int] = []
		for index: int in game.rivals.size():
			assert_true(ThreeTreeGame.has_parts(RivalTrees.of(game, index)), "rival on parts")
			start.append(RivalTrees.of(game, index).growth.held().size())
		_play(game)
		for index: int in game.rivals.size():
			if game.rivals[index]["populations"].is_empty():
				continue
			var grown: int = RivalTrees.of(game, index).growth.held().size()
			assert_true(grown > start[index], "seed %d rival %d grew" % [seed_value, index])
		if seed_value <= 2:
			var again := GameState.new_game(seed_value, seed_value % 2 == 0, true)
			_play(again)
			assert_eq(_summary(again), _summary(game), "seed %d twice" % seed_value)


func test_the_species_grows_from_the_plan_of_its_seed() -> void:
	var game := GameState.new_game(3, true, true)
	var plan: String = CreatureForm.of(3).plan
	assert_eq(game.three.growth._animal._plan, plan)
	assert_eq(GameReport.take(game, {})["evolution"], GameReport.PART_TREES)
	var old := GameState.new_game(3, true)
	assert_true(not ThreeTreeGame.has_parts(old.three), "off by default")
	assert_eq(GameReport.take(old, {})["evolution"], GameReport.THREE_TREES)


func test_open_now_names_the_part_and_unlock_grows_there() -> void:
	var game := GameState.new_game(5, true, true)
	game.evolution_points = 1000
	var offers: Array[Dictionary] = game.three.open_now(game)
	assert_true(not offers.is_empty(), "something is open")
	var first: Dictionary = offers[0]
	assert_true(first["part"] != "", "a trait of a tree names its part")
	assert_eq(first["cost"], game.three.cost(first["id"], first["part"]))
	assert_true(game.three.unlock(game, first["id"], "", first["part"]), "unlocked")
	assert_true(game.three.growth.held().has(first["id"]), "held")
	assert_eq(game.three.why_not_shed(first["id"], ""), ThreeTreeGame.NEVER_SHED)
	assert_true(not game.three.shed(game, first["id"], ""), "never shed")


func test_a_replaced_trait_gives_no_stats_or_abilities_and_the_history_says_so() -> void:
	var game := _water_game_with_plains_away()
	game.evolution_points = 10000
	var three: RefCounted = game.three
	three.unlock(game, "stubby_legs", "", PartGrowth.FRONT)
	three.unlock(game, "fins", "", PartGrowth.FRONT)
	assert_true(three.unlock(game, "fins", "", PartGrowth.BACK), "fins at both ends")
	assert_true(not three.growth.held().has("stubby_legs"), "the legs are gone")
	assert_true(not three.growth.abilities("").has("walk"), "and so is walking")
	assert_eq(three.growth.stats(""), three.growth.stats_of("fins"), "only the fins count")
	var first := "stubby_legs"
	var second := "fins"
	var told := "%s took the place of %s" % [three.name_of(second), three.name_of(first)]
	var said := false
	for entry: Dictionary in game.history:
		said = said or String(entry.get("text", "")).contains(told)
	assert_true(said, told)


func test_a_species_that_replaces_its_legs_cannot_reach_the_plains_but_keeps_its_group() -> void:
	var game := _water_game_with_plains_away()
	var three: RefCounted = game.three
	game.evolution_points = 10000
	var plains := -1
	for region: Dictionary in game.region_map.regions:
		if region["biome"] == PLAINS:
			plains = region["id"]
	game.populations[plains] = game.START_POPULATION
	three.sync_groups(game)
	assert_true(three.unlock(game, "stubby_legs", "", PartGrowth.FRONT), "legs at both ends")
	assert_true(three.reaches(game, PLAINS), "legs walk into the plains")
	assert_true(three.unlock(game, "fins", "", PartGrowth.FRONT), "fins in front")
	assert_true(three.reaches(game, PLAINS), "the back legs still walk")
	assert_true(three.unlock(game, "fins", "", PartGrowth.BACK), "fins behind")
	assert_true(not three.reaches(game, PLAINS), "fins do not walk into the plains")
	assert_true(not game.is_open(plains), "the plains are shut to new groups")
	game.end_turn()
	assert_true(game.populations.has(plains), "the group in the plains stays")
	assert_true(three.groups.has_group(PLAINS), "and stays a group")


func test_the_creature_holds_its_limbs_and_its_traits_of_the_parts() -> void:
	var game := GameState.new_game(5, true, true)
	game.evolution_points = 1000
	var first := _take_limb(game, "", "")
	var look := GroupCreature.look(game, GroupCreature.shown_biome(game))
	assert_eq(look["limbs"], game.three.growth.limbs())
	assert_true(look["traits"].has(first), "the trait of the parts is in the look")
	assert_true(GroupCreature.holds(game, "", first), "the creature holds it")
	var drawn := GroupCreature.of(game, GroupCreature.shown_biome(game))
	assert_true(not drawn["primitives"].is_empty(), "the creature is drawn")


func test_the_parts_answer_for_the_spark_and_an_answer_as_the_three_trees_do() -> void:
	var game := GameState.new_game(5, true, true)
	var growth: RefCounted = game.three.growth
	var spark := ThreeTreeGame.HeldTraits.SPARK_ID
	var answer: String = ThreeTrees.answers()[0]["id"]
	for id: String in [spark, answer]:
		assert_eq(
			growth.is_useless_in(id, DEEP_CAVES), ThreeTrees.is_useless_in(id, DEEP_CAVES), id
		)
		assert_eq(growth.can_grow(id), ThreeTrees.can_grow(id, growth._dials), id)


func test_the_answer_line_names_the_price_of_the_part_it_grows_on() -> void:
	var found := _trait_with_two_prices()
	var game: RefCounted = found["game"]
	var id: String = found["id"]
	var back: int = game.three.cost(id, PartGrowth.BACK)
	assert_true(back != game.three.cost(id, PartGrowth.FRONT), "the two limbs cost apart")
	var entry := {}
	for candidate: Dictionary in Remedies.three_candidates(game, ""):
		if candidate["id"] == id and candidate["part"] == PartGrowth.BACK:
			entry = candidate
	assert_eq(entry["cost"], back, "the candidate holds the price of its part")
	var remedy := {"entry": entry, "left": 20, "without": 10, "short": 0}
	var why: String = Remedies.answer_line(remedy)["why"]
	assert_true(why.begins_with("%d EP." % back), why)


func test_a_rival_never_takes_a_trait_that_shuts_it_out_of_its_land() -> void:
	var game := _water_game_with_plains_away()
	var plains := -1
	for region: Dictionary in game.region_map.regions:
		if region["biome"] == PLAINS:
			plains = region["id"]
	game.rivals[0]["home"] = game.start_region
	game.rivals[0]["populations"] = {plains: game.START_POPULATION}
	var rival: RefCounted = RivalTrees.of(game, 0)
	rival.growth = PartGrowth.new(game.three.growth._animal._plan, game.three.growth._dials)
	rival.growth.take("stubby_legs", 0, PartGrowth.FRONT)
	rival.growth.take("fins", 0, PartGrowth.FRONT)
	rival._changed()
	rival.sync_groups(game)
	assert_true(rival.reaches(game, PLAINS), "the back legs walk into the plains")
	var shuts := func(choice: Dictionary) -> bool:
		return choice["id"] == "fins" and choice["part"] == PartGrowth.BACK
	assert_true(RivalTrees._choices(rival).any(shuts), "fins behind are open")
	var kept := RivalTrees._open_choices(game, rival)
	assert_true(not kept.any(shuts), "but fins behind would shut the plains")
	var elsewhere := func(choice: Dictionary) -> bool:
		return not PartGrowth.LIMBS.has(choice["part"])
	assert_true(kept.any(elsewhere), "a trait away from the limbs is kept")


## A part-trees game where one trait is open on both limbs, and the front has grown more.
func _trait_with_two_prices() -> Dictionary:
	for seed_value: int in range(1, 60):
		var game := GameState.new_game(seed_value, true, true)
		game.evolution_points = 10000
		var legs := _take_limb(game, "", "")
		if legs == "" or _take_limb(game, legs, PartGrowth.FRONT) == "":
			continue
		var on_front := {}
		for choice: Dictionary in game.three.growth.choices("body"):
			if choice["part"] == PartGrowth.FRONT:
				on_front[choice["id"]] = true
		for choice: Dictionary in game.three.growth.choices("body"):
			if choice["part"] == PartGrowth.BACK and on_front.has(choice["id"]):
				return {"game": game, "id": choice["id"]}
	assert_true(false, "a trait open on both limbs")
	return {}


## The first game from seed 1 on where fins can grow and the plains are not the home land.
func _water_game_with_plains_away() -> RefCounted:
	for seed_value: int in range(1, 60):
		var game := GameState.new_game(seed_value, true, true)
		var home: String = game.region_map.regions[game.start_region]["biome"]
		if home == PLAINS or not game.three.growth.can_grow("fins"):
			continue
		for region: Dictionary in game.region_map.regions:
			if region["biome"] == PLAINS:
				return game
	assert_true(false, "a seed with water and plains")
	return null


## Takes an open limb trait on the part, or on any limb when part is "", that is not
## not_id, and returns its id, or "" when none is open.
func _take_limb(game: RefCounted, not_id: String, part: String) -> String:
	for choice: Dictionary in game.three.growth.choices("body"):
		var on_limb: bool = PartGrowth.LIMBS.has(choice["part"])
		if not on_limb or choice["id"] == not_id or (part != "" and choice["part"] != part):
			continue
		if game.three.unlock(game, choice["id"], "", choice["part"]):
			return choice["id"]
	return ""


## Each turn: spread and answer as ScriptedPlay does, take the cheapest open trait of a
## tree, keep a waiting mutation, end the turn.
func _play(game: RefCounted) -> void:
	for turn: int in TURNS:
		ScriptedPlay.spread_and_answer(game)
		var cheapest := {}
		for offer: Dictionary in game.three.open_now(game):
			if offer["biome"] != "":
				continue
			if cheapest.is_empty() or offer["cost"] < cheapest["cost"]:
				cheapest = offer
		if not cheapest.is_empty():
			game.three.unlock(game, cheapest["id"], "", cheapest["part"])
		if game.mutation.waits(game):
			game.mutation.keep(game)
		game.end_turn()


func _summary(game: RefCounted) -> Dictionary:
	var rivals: Array = []
	for index: int in game.rivals.size():
		rivals.append(RivalTrees.of(game, index).growth.held())
	return {
		"turn": game.turn,
		"held": game.three.growth.held(),
		"points": game.evolution_points,
		"populations": game.populations.duplicate(),
		"rivals": rivals,
		"history": game.history.size(),
	}
