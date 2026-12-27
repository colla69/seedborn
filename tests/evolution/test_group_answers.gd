extends "res://tests/test_case.gd"

const GroupAnswers := preload("res://src/evolution/group_answers.gd")

const ICE := "ice_sheet"
const PLAINS := "plains"
const ROOMY := {"body": 3, "senses": 3, "metabolism": 3}
const NONE := {}


func test_a_danger_that_comes_opens_level_1_on_every_tree() -> void:
	var groups := _group_at(ICE)
	var happened := _cold_comes(groups, ROOMY)
	assert_eq(_traits(happened["sprouted"]), ["winter_down", "heat_pits", "quick_warmth"])
	assert_eq(groups.offers(ICE).size(), 3)
	for offer: Dictionary in groups.offers(ICE):
		assert_eq(offer["level"], 1)


func test_level_2_opens_only_when_the_danger_comes_again() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	var lasting := groups.end_stretch({ICE: ["cold"]}, NONE, ROOMY, NONE)
	assert_eq(lasting["sprouted"], [], "a lasting danger opens nothing new")
	_calm(groups, ROOMY)
	var again := _cold_comes(groups, ROOMY)
	assert_true(_traits(again["sprouted"]).has("deep_down"))
	assert_true(_traits(again["sprouted"]).has("heat_pits"))


func test_offers_wither_at_the_end_of_the_first_stretch_without_the_danger() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.end_stretch({ICE: ["cold"]}, NONE, ROOMY, NONE)
	assert_eq(groups.offers(ICE).size(), 3, "offers stay while the danger stays")
	var calm := _calm(groups, ROOMY)
	assert_eq(_traits(calm["withered"]), ["winter_down", "heat_pits", "quick_warmth"])
	assert_eq(groups.offers(ICE), [])


func test_entries_name_the_biome_danger_and_trait() -> void:
	var groups := _group_at(ICE)
	var happened := _cold_comes(groups, ROOMY)
	assert_eq(happened["sprouted"][0], {"biome": ICE, "danger": "cold", "trait": "winter_down"})


func test_a_side_branch_takes_the_lowest_free_step() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.end_stretch({ICE: ["cold", "heat"]}, {ICE: ["heat"]}, ROOMY, NONE)
	groups.take(ICE, "heat", "body")
	groups.take(ICE, "cold", "body")
	assert_eq(groups.branch_step("body", "heat"), 1)
	assert_eq(groups.branch_step("body", "cold"), 2)


func test_an_offer_without_a_free_step_stays_visible_and_closed() -> void:
	var groups := _group_at(ICE)
	var one_step := {"body": 1, "senses": 0, "metabolism": 1}
	_cold_comes(groups, one_step)
	var senses := _offer(groups, ICE, "senses")
	assert_eq(senses["open"], false)
	assert_eq(senses["reason"], "Needs a free step on this tree")
	assert_eq(groups.take(ICE, "cold", "senses"), 0)
	assert_eq(groups.held_level(ICE, "cold", "senses"), 0)
	groups.take(ICE, "cold", "body")
	groups.end_stretch({ICE: ["cold", "heat"]}, {ICE: ["heat"]}, one_step, NONE)
	assert_eq(_offer(groups, ICE, "body", "heat")["open"], false, "the one body step is used")


func test_the_same_answer_in_two_groups_takes_one_place_and_each_pays() -> void:
	var groups := _group_at(ICE)
	groups.settle(PLAINS)
	var one_step := {"body": 1, "senses": 1, "metabolism": 1}
	groups.end_stretch(
		{ICE: ["cold"], PLAINS: ["cold"]}, {ICE: ["cold"], PLAINS: ["cold"]}, one_step, NONE
	)
	assert_eq(groups.take(ICE, "cold", "body"), 10)
	assert_eq(_offer(groups, PLAINS, "body")["open"], true)
	assert_eq(groups.take(PLAINS, "cold", "body"), 10)
	assert_eq(groups.shed(ICE, "cold", "body"), 5)
	assert_eq(groups.branch_step("body", "cold"), 1, "the plains still hold it")


func test_level_1_costs_10_level_2_25_more_and_shedding_gives_back_half() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	assert_eq(groups.take(ICE, "cold", "body"), 10)
	_calm(groups, ROOMY)
	_cold_comes(groups, ROOMY)
	assert_eq(groups.take(ICE, "cold", "body"), 25)
	assert_eq(groups.held_level(ICE, "cold", "body"), 2)
	assert_eq(groups.shed(ICE, "cold", "body"), 17)
	assert_eq(groups.held_level(ICE, "cold", "body"), 0)
	assert_eq(groups.branch_step("body", "cold"), GroupAnswers.NO_STEP)


func test_shedding_level_1_sets_an_open_level_2_offer_back_to_level_1() -> void:
	var groups := _group_at(ICE)
	var one_step := {"body": 1, "senses": 1, "metabolism": 1}
	_cold_comes(groups, one_step)
	groups.take(ICE, "cold", "body")
	_cold_comes(groups, one_step)
	assert_eq(_offer(groups, ICE, "body")["level"], 2)
	assert_eq(groups.shed(ICE, "cold", "body"), 5)
	var offer := _offer(groups, ICE, "body")
	assert_eq(offer["level"], 1, "cold is still there, so level 1 is offered again")
	assert_eq(offer["cost"], 10)
	assert_eq(groups.take(ICE, "cold", "body"), 10)
	assert_eq(groups.held_level(ICE, "cold", "body"), 1)
	assert_eq(groups.branch_step("body", "cold"), 1, "the new branch grows on a real step")


func test_harm_falls_by_20_per_level_down_to_20() -> void:
	var groups := _group_at(ICE)
	assert_eq(groups.harm_percent(ICE, "cold"), 100)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	assert_eq(groups.harm_percent(ICE, "cold"), 80)
	groups.take(ICE, "cold", "senses")
	groups.take(ICE, "cold", "metabolism")
	assert_eq(groups.harm_percent(ICE, "cold"), 40)
	_calm(groups, ROOMY)
	_cold_comes(groups, ROOMY)
	for tree_id: String in ["body", "senses", "metabolism"]:
		groups.take(ICE, "cold", tree_id)
	assert_eq(groups.harm_percent(ICE, "cold"), 20)
	assert_eq(groups.harm_percent(ICE, "heat"), 100)


func test_an_answer_warns_after_two_calm_stretches_and_fades_at_the_third() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	assert_eq(_calm(groups, ROOMY)["fading"], [])
	assert_eq(_traits(_calm(groups, ROOMY)["fading"]), ["winter_down"])
	assert_eq(_traits(_calm(groups, ROOMY)["faded"]), ["winter_down"])
	assert_eq(groups.held_level(ICE, "cold", "body"), 0)


func test_an_answer_stays_while_it_alone_lets_the_group_live_there() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	groups.take(ICE, "cold", "metabolism")
	var needs_warmth := {ICE: ["warm"]}
	for i: int in 3:
		groups.end_stretch(NONE, NONE, ROOMY, needs_warmth)
	assert_eq(
		groups.held_level(ICE, "cold", "body") + groups.held_level(ICE, "cold", "metabolism"), 1
	)
	for i: int in 3:
		groups.end_stretch(NONE, NONE, ROOMY, needs_warmth)
	assert_eq(groups.harm_percent(ICE, "cold"), 80, "the last warm answer never fades")
	var trees_warm := {ICE: ["warm"]}
	var warned := groups.end_stretch(NONE, NONE, ROOMY, needs_warmth, trees_warm)
	assert_eq(_traits(warned["fading"]), ["quick_warmth"], "a kept answer is announced first")
	assert_eq(groups.harm_percent(ICE, "cold"), 80)
	groups.end_stretch(NONE, NONE, ROOMY, needs_warmth, trees_warm)
	assert_eq(groups.harm_percent(ICE, "cold"), 100, "it fades once the trees keep it warm")


func test_a_gift_does_not_hold_off_the_fading_of_other_answers() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	_calm(groups, ROOMY)
	_calm(groups, ROOMY)
	groups.give(ICE, "heat_pits")
	assert_eq(_traits(_calm(groups, ROOMY)["faded"]), ["winter_down"])
	assert_eq(groups.held_level(ICE, "cold", "senses"), 1, "the gift has its own three stretches")
	assert_eq(groups.stretches_away(ICE, "cold"), 3)


func test_newcomers_take_on_the_answers_of_the_group_they_join() -> void:
	var groups := _group_at(ICE)
	groups.settle(PLAINS)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	groups.join(ICE, PLAINS)
	assert_eq(groups.held_level(PLAINS, "cold", "body"), 0)


func test_the_first_in_an_empty_biome_bring_their_answers_unpaid() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	groups.join(ICE, PLAINS)
	assert_eq(groups.held_level(PLAINS, "cold", "body"), 1)
	assert_eq(groups.offers(PLAINS), [], "offers stay with the group they came to")
	assert_eq(groups.shed(PLAINS, "cold", "body"), 0)
	assert_eq(groups.branch_step("body", "cold"), 1, "the ice sheet still holds it")


func test_a_group_with_nobody_left_loses_its_answers_and_offers() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	groups.leave(ICE)
	assert_eq(groups.has_group(ICE), false)
	assert_eq(groups.offers(ICE), [])
	assert_eq(groups.branch_step("body", "cold"), GroupAnswers.NO_STEP)


func test_a_mutation_gives_a_level_1_answer_that_has_a_place() -> void:
	var groups := _group_at(ICE)
	var body_only := {"body": 1, "senses": 0, "metabolism": 0}
	groups.set_places(body_only)
	var free := groups.free_answers(ICE)
	assert_true(free.has("winter_down"))
	assert_true(not free.has("heat_pits"), "the senses tree has no step")
	assert_true(not free.has("deep_down"), "only level 1")
	groups.give(ICE, "winter_down")
	assert_eq(groups.held_level(ICE, "cold", "body"), 1)
	assert_eq(groups.free_answers(ICE).has("winter_down"), false)
	assert_eq(groups.free_answers(ICE).has("hard_shell"), false, "the one body step is used")
	assert_eq(groups.shed(ICE, "cold", "body"), 0)


func test_a_step_with_a_side_branch_cannot_be_shed_while_no_other_is_free() -> void:
	var groups := _group_at(ICE)
	var two_steps := {"body": 2, "senses": 1, "metabolism": 1}
	_cold_comes(groups, two_steps)
	groups.end_stretch({ICE: ["cold", "heat"]}, {ICE: ["heat"]}, two_steps, NONE)
	groups.take(ICE, "heat", "body")
	groups.take(ICE, "cold", "body")
	assert_eq(
		groups.can_shed_step("body", two_steps), {"ok": false, "reason": "Shed Winter Down first"}
	)
	groups.shed(ICE, "heat", "body")
	assert_eq(groups.can_shed_step("body", two_steps)["ok"], true)
	groups.set_places({"body": 1, "senses": 1, "metabolism": 1})
	assert_eq(groups.branch_step("body", "cold"), 1, "it moves down to the free step")


func test_a_long_run_from_one_danger_to_calm() -> void:
	var groups := _group_at(ICE)
	_cold_comes(groups, ROOMY)
	groups.take(ICE, "cold", "body")
	assert_eq(_traits(_calm(groups, ROOMY)["withered"]), ["heat_pits", "quick_warmth"])
	var again := _cold_comes(groups, ROOMY)
	assert_eq(_traits(again["sprouted"]), ["deep_down", "heat_pits", "quick_warmth"])
	assert_eq(groups.take(ICE, "cold", "body"), 25)
	_calm(groups, ROOMY)
	assert_eq(_traits(_calm(groups, ROOMY)["fading"]), ["deep_down"])
	assert_eq(_traits(_calm(groups, ROOMY)["faded"]), ["deep_down"])
	assert_eq(groups.held_level(ICE, "cold", "body"), 0)
	assert_eq(groups.harm_percent(ICE, "cold"), 100)


func _group_at(biome: String) -> GroupAnswers:
	var groups := GroupAnswers.new()
	groups.settle(biome)
	return groups


func _cold_comes(groups: GroupAnswers, places: Dictionary) -> Dictionary:
	return groups.end_stretch({ICE: ["cold"]}, {ICE: ["cold"]}, places, NONE)


func _calm(groups: GroupAnswers, places: Dictionary) -> Dictionary:
	return groups.end_stretch(NONE, NONE, places, NONE)


func _offer(
	groups: GroupAnswers, biome: String, tree_id: String, danger: String = "cold"
) -> Dictionary:
	for offer: Dictionary in groups.offers(biome):
		if offer["tree"] == tree_id and offer["danger"] == danger:
			return offer
	return {}


func _traits(entries: Array) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in entries:
		ids.append(entry["trait"])
	return ids
