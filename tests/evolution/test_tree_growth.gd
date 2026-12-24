extends "res://tests/test_case.gd"

const TreeGrowth := preload("res://src/evolution/tree_growth.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")

const MIDDLE := 2
const SENSES_PATHS: Array[String] = ["sight", "hearing", "touch"]
const METABOLISM_PATHS: Array[String] = ["sun", "hunter", "stores"]


func test_every_dealt_path_is_open_at_step_1() -> void:
	var growth := _growth(["water_and_air", "hands", "crawler"], _planet("water", MIDDLE))
	assert_eq(_open_ids(growth, "body"), ["fins", "strong_legs", "eight_legs"])


func test_a_trait_the_planet_cannot_grow_says_what_it_needs() -> void:
	var growth := _growth(["water_and_air", "hands", "crawler"], _planet("none", MIDDLE))
	var needs: Dictionary = ThreeTrees.trait_by_id("fins")["planet"]
	assert_eq(_reasons(growth, "body")[0], "Needs %s" % ConditionIcons.requires(needs))


func test_a_path_two_away_is_too_far_and_hands_waits_for_step_5() -> void:
	var growth := _growth(["water_and_air", "hands", "crawler"], _planet("water", MIDDLE))
	growth.take("fins", 5)
	assert_eq(
		_reasons(growth, "body"),
		["", TreeGrowth.HANDS_TEXT, "Too far from Water and air"],
	)


func test_the_far_side_opens_when_nothing_beside_can_grow() -> void:
	var growth := _growth(["water_and_air", "hands", "crawler"], _planet("water", 0))
	growth.take("fins", 5)
	assert_true(_reasons(growth, "body")[0].begins_with("Needs "), "no gliding in thin air")
	assert_eq(_open_ids(growth, "body"), ["pincers"])


func test_the_order_of_the_deal_decides_who_can_cross() -> void:
	var beside := _growth(["crawler", "water_and_air", "hands"], _planet("water", MIDDLE))
	var apart := _growth(["crawler", "hands", "water_and_air"], _planet("water", MIDDLE))
	beside.take("eight_legs", 5)
	apart.take("eight_legs", 5)
	assert_eq(_open_ids(beside, "body"), ["pincers", "gliding_fins"])
	assert_eq(_reasons(apart, "body")[2], "Too far from Crawler")


func test_names_giving_leaves_out_a_path_the_species_can_never_cross_to() -> void:
	var moving: Array = ["walk", "glide", "fly_few", "fly_far"]
	var beside := _growth(["crawler", "water_and_air", "hands"], _planet("water", 3))
	var apart := _growth(["water_and_air", "hands", "crawler"], _planet("water", 3))
	beside.take("eight_legs", 5)
	apart.take("eight_legs", 5)
	assert_eq(
		beside.names_giving(moving, "plains"),
		["Gliding Fins", "Sucker Arms", "Four Wings", "Sky Wings"],
	)
	assert_eq(apart.names_giving(moving, "plains"), [] as Array[String])


func test_a_species_crosses_both_ways() -> void:
	var growth := _growth(["water_and_air", "hands", "crawler"], _planet("water", MIDDLE))
	growth.take("big_ears", 5)
	growth.take("long_feelers", 10)
	growth.take("sound_map", 20)
	growth.take("third_eye", 35)
	assert_eq(growth.held(), ["big_ears", "long_feelers", "sound_map", "third_eye"])


func test_hands_is_joined_at_step_5() -> void:
	var growth := _growth(["crawler", "hands", "water_and_air"], _planet("water", MIDDLE))
	for trait_id: String in ["eight_legs", "pincers", "quills", "sting_tail"]:
		growth.take(trait_id, growth.cost(trait_id))
		var hands_reason: String = _reasons(growth, "body")[1]
		var expected := "" if growth.height("body") == 4 else TreeGrowth.HANDS_TEXT
		assert_eq(hands_reason, expected, "after %s" % trait_id)
	growth.take("giant_body", 60)
	assert_eq(growth.held(), ["eight_legs", "pincers", "quills", "sting_tail", "giant_body"])
	assert_eq(growth.choices("body"), [] as Array[Dictionary])


func test_hands_can_be_left() -> void:
	var growth := _growth(["crawler", "hands", "water_and_air"], _planet("water", MIDDLE))
	growth.take("strong_legs", 5)
	assert_eq(_open_ids(growth, "body"), ["pincers", "knuckle_walk", "gliding_fins"])


func test_the_cost_grows_by_step() -> void:
	var growth := _growth(["crawler", "hands", "water_and_air"], _planet("water", MIDDLE))
	var costs: Array[int] = []
	for trait_id: String in ["eight_legs", "pincers", "quills", "sting_tail", "great_horns"]:
		costs.append(growth.cost(trait_id))
	assert_eq(costs, [5, 10, 20, 35, 60] as Array[int])


func test_shedding_gives_back_half_and_opens_the_step_again() -> void:
	var growth := _growth(["crawler", "water_and_air", "hands"], _planet("water", MIDDLE))
	growth.take("eight_legs", 5)
	growth.take("pincers", 10)
	assert_eq(growth.shed("body"), 5)
	assert_eq(growth.shed("body"), 2)
	growth.take("fins", 5)
	growth.take("gliding_fins", 10)
	assert_eq(growth.held(), ["fins", "gliding_fins"])


func test_a_free_step_sheds_for_nothing() -> void:
	var growth := _growth(["crawler", "water_and_air", "hands"], _planet("water", MIDDLE))
	growth.take("eight_legs", 0)
	assert_eq(growth.shed("body"), 0)
	assert_eq(growth.held(), [] as Array[String])


func test_closed_by_names_the_other_traits_of_the_step() -> void:
	var growth := _growth(["crawler", "water_and_air", "hands"], _planet("water", MIDDLE))
	assert_eq(growth.closed_by("fins"), ["Eight Legs", "Strong Legs"] as Array[String])


func test_held_lists_the_lowest_step_first() -> void:
	var growth := _growth(["crawler", "water_and_air", "hands"], _planet("water", MIDDLE))
	growth.take("big_eyes", 5)
	growth.take("eight_eyes", 10)
	growth.take("eight_legs", 5)
	growth.take("hunter_gut", 5)
	assert_eq(growth.held(), ["eight_legs", "big_eyes", "hunter_gut", "eight_eyes"])


func test_useless_traits_count_nothing_in_their_biome() -> void:
	var growth := _growth(["crawler", "water_and_air", "hands"], _planet("water", MIDDLE))
	growth.take("big_eyes", 5)
	growth.take("turning_ears", 10)
	assert_eq(growth.abilities("deep_caves"), ["dark"] as Array[String])
	assert_eq(growth.stats("deep_caves"), ThreeTrees.stats("turning_ears"))
	var both := ThreeTrees.stats("big_eyes")
	for stat: String in ThreeTrees.stats("turning_ears"):
		both[stat] = both.get(stat, 0) + ThreeTrees.stats("turning_ears")[stat]
	assert_eq(growth.stats("plains"), both)


func test_the_spark_opens_through_tool_hands_while_it_is_held() -> void:
	var growth := _growth(["hands", "crawler", "water_and_air"], _planet("water", MIDDLE))
	for trait_id: String in ["strong_legs", "knuckle_walk", "upright_walk", "tool_hands"]:
		growth.take(trait_id, growth.cost(trait_id))
	for trait_id: String in ["big_ears", "turning_ears", "sound_map", "deep_call"]:
		growth.take(trait_id, growth.cost(trait_id))
	assert_eq(_met(growth.spark_needs(100)), [true, true, true])
	assert_eq(growth.spark_needs(100)[0]["progress"], "4 of 4")
	growth.shed("body")
	assert_eq(_met(growth.spark_needs(100)), [true, false, true])
	assert_eq(growth.spark_needs(100)[1]["progress"], "4 of 5")


func test_the_spark_opens_through_a_full_tree() -> void:
	var growth := _growth(["crawler", "hands", "water_and_air"], _planet("water", MIDDLE))
	for trait_id: String in ["eight_legs", "pincers", "quills", "sting_tail", "great_horns"]:
		growth.take(trait_id, growth.cost(trait_id))
	for trait_id: String in ["big_ears", "turning_ears", "sound_map"]:
		growth.take(trait_id, growth.cost(trait_id))
	var needs := growth.spark_needs(40)
	assert_eq(_met(needs), [false, true, false])
	assert_eq(needs[0]["progress"], "3 of 4")
	assert_eq(needs[2]["progress"], "40 of 100")


func _growth(body: Array[String], dials: Dictionary) -> TreeGrowth:
	var paths := {"body": body, "senses": SENSES_PATHS, "metabolism": METABOLISM_PATHS}
	return TreeGrowth.new(paths, dials)


func _planet(liquid: String, atmosphere: int) -> Dictionary:
	return {
		"temperature": MIDDLE,
		"light": MIDDLE,
		"gravity": MIDDLE,
		"radiation": MIDDLE,
		"atmosphere": atmosphere,
		"liquid": liquid,
		"geology": [],
	}


func _open_ids(growth: TreeGrowth, tree_id: String) -> Array:
	var ids: Array = []
	for choice: Dictionary in growth.choices(tree_id):
		if choice["open"]:
			ids.append(choice["id"])
	return ids


func _reasons(growth: TreeGrowth, tree_id: String) -> Array:
	var reasons: Array = []
	for choice: Dictionary in growth.choices(tree_id):
		reasons.append(choice["reason"])
	return reasons


func _met(needs: Array[Dictionary]) -> Array:
	var met: Array = []
	for need: Dictionary in needs:
		met.append(need["met"])
	return met
