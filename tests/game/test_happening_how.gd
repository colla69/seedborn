## The "How it works" answers of the "What's happening?" page.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Happening := preload("res://src/game/happening.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const TreeGrowth := preload("res://src/evolution/tree_growth.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")


func test_the_way_off_the_planet_names_the_needs_of_the_spark() -> void:
	var game := GameState.new_game_on_paths(42, true)
	var way_out: String = Happening.how_it_works(game)[6]["answer"]
	assert_eq(Happening.how_it_works(game)[6]["question"], "How do I get off this planet?")
	for number: int in [
		TreeGrowth.SENSES_STEP_FOR_SPARK, ThreeTrees.STEPS, TreeGrowth.SPARK_POINTS
	]:
		assert_true(_has_number(way_out, number), "%d in %s" % [number, way_out])
	assert_true(way_out.contains("Tool Hands"), way_out)
	assert_true(way_out.contains(HeldTraits.SPARK_NAME), way_out)
	assert_true(way_out.contains("chapter 2"), way_out)


func test_how_it_works_answers_eight_questions_with_the_game_numbers() -> void:
	var game := GameState.new_game_on_paths(42, true)
	game.end_turn()
	var last_step := 0
	for payment: Dictionary in game.last_step_points:
		last_step += payment["amount"]
	assert_true(last_step > 0, "seed 42 earns EP in its first step")
	var questions := Happening.how_it_works(game)
	var asked: Array[String] = []
	for entry: Dictionary in questions:
		asked.append(entry["question"])
	assert_eq(
		asked,
		(
			[
				"What is EP and how do I get more?",
				"What does fit mean?",
				"What are dangers and answers?",
				"Why do regions shrink?",
				"What do rivals want?",
				"What happens in an event?",
				"How do I get off this planet?",
				"What do the marks on the map mean?",
			]
			as Array[String]
		)
	)
	var ep: String = questions[0]["answer"]
	for number: int in [GameState.BASE_POINTS, GameState.EVENT_SURVIVAL_POINTS]:
		assert_true(_has_number(ep, number), "%d in %s" % [number, ep])
	assert_true(ep.ends_with("Last step you earned %d." % last_step), ep)
	var dangers: String = questions[2]["answer"]
	for number: int in [GroupAnswers.HARM_PER_LEVEL, GroupAnswers.FADE_AFTER]:
		assert_true(_has_number(dangers, number), "%d in %s" % [number, dangers])
	var shrink: String = questions[3]["answer"]
	assert_true(_has_number(shrink, GameState.GROWTH_FIT), shrink)
	var sentence_end := RegEx.create_from_string("[.!?](\\s|$)")
	for entry: Dictionary in questions.slice(0, questions.size() - 1):
		var answer: String = entry["answer"]
		assert_true(not answer.is_empty(), entry["question"])
		assert_true(sentence_end.search_all(answer).size() <= 4, answer)
	assert_eq(questions[-1]["answer"], "")


func test_the_ep_answer_ranks_pressure_hexes_by_what_they_earn_not_by_fit() -> void:
	var game := GameState.new_game_on_paths(42, true)
	var ep: String = Happening.how_it_works(game)[0]["answer"]
	var hexes := "in the %d hexes that earn the most" % GameState.SkipEnd.PRESSURE_HEXES
	assert_true(ep.contains(hexes), ep)
	assert_true(not ep.contains("lowest"), ep)


func test_the_fit_answer_names_the_stats_the_best_land_weighs_most() -> void:
	var game := GameState.new_game_on_paths(42, true)
	var region: int = game.populations.keys()[0]
	var answer: String = Happening.how_it_works(game)[1]["answer"]
	assert_true(_has_number(answer, GameState.FIT_MAX), answer)
	assert_true(answer.contains(TurnHint.region_name(game, region, TurnHint.biome_names())), answer)
	for stat: Dictionary in StatScore.heaviest(StatScore.GROWTH, game.weights_of(region), 3):
		assert_true(answer.contains(stat["name"]), "%s in %s" % [stat["name"], answer])


func _has_number(text: String, number: int) -> bool:
	return RegEx.create_from_string("\\b%d\\b" % number).search(text) != null
