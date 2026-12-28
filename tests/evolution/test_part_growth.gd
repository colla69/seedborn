# gdlint: disable=max-public-methods
## One test for each rule of "How a tree grows" in research/concept.md, and a walk that
## plays every plan on planets with every liquid and each dial low and high.
extends "res://tests/test_case.gd"

const PartGrowth := preload("res://src/evolution/part_growth.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartPlanets := preload("res://tests/evolution/part_planets.gd")
const Planet := preload("res://src/world/planet.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

const PLANS: Array[String] = ["walker", "coil", "star", "bell"]
const TREES: Array[String] = ["body", "senses", "metabolism"]
## The ability of each Spark need, to its place in spark_needs().
const SPARK_NEED_OF := {"hold": 0, "late_sense": 2, "late_energy": 3}
const WALK_SEED := 679
const WALK_LABEL := "part_growth_walk"
const RANDOM_STEPS := 6
const MAX_STEPS := 80
const WALK_MS := 20000
const WAY_MS := 50

# A trait grows from another trait.


func test_a_trait_opens_the_traits_that_name_it() -> void:
	var growth := _walker()
	assert_true(_choice(growth, "digging_claws").is_empty())
	_grow(growth, "stubby_legs")
	assert_eq(_choice(growth, "digging_claws")["why"], {"kind": "grows_from", "id": "stubby_legs"})


func test_some_traits_are_open_to_every_animal() -> void:
	assert_eq(_choice(_walker(), "stubby_legs")["why"], {"kind": "everyone", "id": ""})


func test_a_choice_has_its_part_and_is_open() -> void:
	var choice := _choice(_walker(), "big_eyes")
	assert_eq(choice["part"], "eyes")
	assert_eq(choice["open"], true)
	assert_eq(choice["reason"], "")
	assert_eq(choice["replaces"], "")


# Bridges.


func test_a_trait_of_another_part_opens_a_trait_as_a_bridge() -> void:
	var growth := _walker()
	_grow(growth, "grazing_mouth")
	assert_eq(_choice(growth, "great_horns")["why"], {"kind": "bridge", "id": "grazing_mouth"})


func test_legs_never_open_arms() -> void:
	var growth := _walker()
	_grow(growth, "stubby_legs")
	assert_eq(_choice(growth, "climbing_hooks", "front")["why"]["kind"], "grows_from")
	_grow(growth, "sucker_arms", "front")
	assert_eq(growth.limbs(), {"front": "sucker_arms", "back": "stubby_legs"})
	assert_true(_choice(growth, "climbing_hooks", "front").is_empty())


func test_four_wings_sky_wings_and_tool_hands_open_nothing_in_their_limb() -> void:
	var growth := _walker()
	_grow(growth, "big_eyes")
	_grow(growth, "night_eyes")
	_grow(growth, "gliding_folds")
	# Night Eyes would open Climbing Hooks as a bridge, but not into a limb with wings.
	assert_true(not _choice(growth, "climbing_hooks", "front").is_empty())
	_grow(growth, "four_wings")
	assert_eq(_ids_on(growth, "front"), ["sky_wings"] as Array[String])
	_grow(growth, "sky_wings")
	assert_eq(_ids_on(growth, "front"), [] as Array[String])
	var hands := _walker()
	_grow(hands, "stubby_legs")
	_grow(hands, "sucker_arms", "front")
	_grow(hands, "tool_hands", "front")
	_grow(hands, "big_eyes")
	_grow(hands, "night_eyes")
	assert_eq(_ids_on(hands, "front"), [] as Array[String])


# One at a time or side by side.


func test_a_new_limb_trait_takes_the_place_of_the_old() -> void:
	var growth := _walker()
	_grow(growth, "stubby_legs")
	assert_eq(_choice(growth, "strong_legs", "back")["replaces"], "stubby_legs")
	_grow(growth, "strong_legs", "back")
	assert_eq(growth.limbs(), {"front": "stubby_legs", "back": "strong_legs"})
	assert_eq(growth.held(), ["stubby_legs", "strong_legs"] as Array[String])


func test_other_parts_collect_traits() -> void:
	var growth := _walker()
	_grow(growth, "thick_plates")
	_grow(growth, "quills")
	assert_eq(growth.held(), ["thick_plates", "quills"] as Array[String])


func test_a_second_eye_of_the_family_replaces_the_first() -> void:
	var growth := _walker()
	_grow(growth, "big_eyes")
	_grow(growth, "night_eyes")
	assert_eq(_choice(growth, "star_sight")["replaces"], "night_eyes")
	_grow(growth, "star_sight")
	assert_eq(growth.held(), ["big_eyes", "star_sight"] as Array[String])
	assert_eq(growth.part_of("night_eyes"), "")


func test_third_eye_keeps_eight_eyes() -> void:
	var growth := _walker()
	_grow(growth, "big_eyes")
	_grow(growth, "eight_eyes")
	assert_eq(_choice(growth, "third_eye")["replaces"], "")
	_grow(growth, "third_eye")
	assert_eq(growth.held(), ["big_eyes", "eight_eyes", "third_eye"] as Array[String])


# The first limbs grow at both ends.


func test_the_first_limbs_grow_at_both_ends() -> void:
	var growth := _walker()
	var fins: Array[String] = []
	for choice: Dictionary in growth.choices("body"):
		if choice["id"] == "fins":
			fins.append(choice["part"])
	assert_eq(fins, ["front"] as Array[String])
	_grow(growth, "fins")
	assert_eq(growth.limbs(), {"front": "fins", "back": "fins"})
	assert_eq(growth.part_of("fins"), "front")


func test_after_the_first_limbs_each_pair_goes_its_own_way() -> void:
	var growth := _walker()
	_grow(growth, "stubby_legs")
	assert_eq(_choice(growth, "fins", "front")["part"], "front")
	assert_eq(_choice(growth, "fins", "back")["part"], "back")
	_grow(growth, "fins", "front")
	assert_eq(growth.limbs(), {"front": "fins", "back": "stubby_legs"})


func test_a_limb_trait_for_one_end_grows_only_there() -> void:
	var growth := _walker()
	_grow(growth, "clinging_roots")
	assert_eq(growth.limbs(), {"front": "", "back": "clinging_roots"})


# A part of the Body is fully grown after five traits.


func test_a_part_of_the_body_is_full_after_five_traits() -> void:
	var growth := _walker()
	for id: String in ["thick_plates", "quills", "brood_pouch", "rolling_shell"]:
		_grow(growth, id)
	assert_true(not growth.is_full("skin"))
	_grow(growth, "spiked_shell")
	assert_true(growth.is_full("skin"))
	assert_eq(_ids_on(growth, "skin"), [] as Array[String])


func test_breath_is_full_after_five_traits() -> void:
	var growth := _walker()
	for id: String in ["big_lungs", "gills", "air_sacs", "smoke_vents"]:
		_grow(growth, id)
	assert_true(not growth.is_full("breath"))
	_grow(growth, "comb_gills")
	assert_true(growth.is_full("breath"))
	assert_eq(_ids_on(growth, "breath"), [] as Array[String])


func test_every_breath_trait_is_on_the_metabolism_tree() -> void:
	assert_eq(PartTraits.ids_on_part("breath").size(), 9)
	for id: String in PartTraits.ids_on_part("breath"):
		assert_eq(PartTraits.trait_by_id(id)["tree"], "metabolism", id)


func test_food_gut_and_energy_never_fill() -> void:
	var growth := _walker()
	for part: String in ["food", "gut", "energy"]:
		for times: int in PartGrowth.PART_COSTS.size() + 1:
			growth._animal._parts[part].append("made_up_%d" % times)
		assert_true(not growth.is_full(part), part)


func test_senses_never_fill() -> void:
	var growth := _walker()
	for id: String in ["big_eyes", "warm_spots", "eyestalks", "eight_eyes", "third_eye"]:
		_grow(growth, id)
	assert_true(not growth.is_full("eyes"))
	assert_true(not _ids_on(growth, "eyes").is_empty())


# Food, gut and energy fit together.


func test_a_gut_must_suit_the_food() -> void:
	var growth := _walker()
	_grow(growth, "grazing_mouth")
	assert_true(not _choice(growth, "long_gut").is_empty())
	assert_true(_choice(growth, "short_gut").is_empty())


func test_energy_needs_a_gut() -> void:
	var growth := _walker()
	_grow(growth, "grazing_mouth")
	assert_eq(_ids_on(growth, "energy"), [] as Array[String])
	_grow(growth, "long_gut")
	assert_eq(_choice(growth, "slow_burn")["why"], {"kind": "everyone", "id": ""})


func test_a_changed_food_switches_off_the_gut_and_lets_it_start_over() -> void:
	var growth := _walker()
	_grow(growth, "grazing_mouth")
	_grow(growth, "long_gut")
	assert_eq(growth.stats(""), _sum_stats(["grazing_mouth", "long_gut"] as Array[String]))
	_grow(growth, "rock_licker")
	assert_eq(growth.held(), ["rock_licker", "long_gut"] as Array[String])
	assert_eq(growth.stats(""), PartTraits.stats("rock_licker"))
	assert_eq(_choice(growth, "acid_gut")["why"], {"kind": "everyone", "id": ""})
	assert_eq(_choice(growth, "acid_gut")["replaces"], "long_gut")


func test_an_energy_can_need_a_certain_gut() -> void:
	var growth := _walker()
	for id: String in ["grazing_mouth", "long_gut", "slow_burn"]:
		_grow(growth, id)
	assert_true(_choice(growth, "poison_blood").is_empty())
	_grow(growth, "poison_gut")
	assert_eq(_choice(growth, "poison_blood")["why"], {"kind": "grows_from", "id": "slow_burn"})


func test_a_need_can_be_one_of_several_such_as_a_certain_food() -> void:
	var growth := _walker()
	_grow(growth, "grazing_mouth")
	_grow(growth, "long_gut")
	assert_true(_choice(growth, "hot_blood").is_empty())
	_grow(growth, "flower_drinker")
	assert_eq(_choice(growth, "hot_blood")["why"], {"kind": "everyone", "id": ""})


func test_a_limb_trait_can_need_a_certain_other_limb() -> void:
	var growth := _walker()
	_grow(growth, "strong_legs")
	assert_true(_choice(growth, "upright_walk").is_empty())
	_grow(growth, "climbing_hooks", "front")
	assert_eq(_choice(growth, "upright_walk")["why"], {"kind": "grows_from", "id": "strong_legs"})


# The planet decides what can grow.


func test_the_planet_decides_what_can_grow() -> void:
	var dry := PartPlanets.middle()
	dry[Planet.LIQUID_DIAL] = "none"
	assert_true(not _choice(_walker(), "fins").is_empty())
	assert_true(_choice(PartGrowth.new("walker", dry), "fins").is_empty())


func test_a_planets_special_traits_appear_only_there() -> void:
	var plain := PartPlanets.middle()
	plain[Planet.GEOLOGY_DIAL] = ["iron"]
	assert_true(not _choice(_walker(), "shard_feet").is_empty())
	assert_true(_choice(PartGrowth.new("walker", plain), "shard_feet").is_empty())


func test_a_trait_useless_in_the_biome_gives_nothing_there() -> void:
	var growth := _walker()
	_grow(growth, "gliding_folds")
	assert_eq(growth.abilities(""), ["glide"] as Array[String])
	assert_eq(growth.abilities("deep_caves"), [] as Array[String])
	assert_eq(growth.stats("deep_caves"), {})


# The starting drop gives a head start.


func test_the_plans_first_traits_are_open_from_the_start() -> void:
	assert_eq(_choice(_walker(), "strong_legs")["why"], {"kind": "plan", "id": ""})
	assert_true(_choice(PartGrowth.new("coil", PartPlanets.middle()), "strong_legs").is_empty())


func test_the_plans_more_traits_open_once_it_holds_a_body_trait() -> void:
	var growth := _walker()
	_grow(growth, "big_eyes")
	assert_true(_choice(growth, "store_tail").is_empty())
	_grow(growth, "thick_plates")
	assert_eq(_choice(growth, "store_tail")["why"], {"kind": "plan", "id": ""})


# Costs.


func test_the_price_rises_by_the_traits_in_the_part_and_all_traits_grown() -> void:
	var growth := _walker()
	assert_eq(growth.cost("thick_plates"), 3)
	_grow(growth, "thick_plates")
	assert_eq(growth.cost("quills"), 6 + 2)
	assert_eq(growth.cost("long_neck"), 3 + 2)
	for id: String in ["quills", "brood_pouch", "rolling_shell"]:
		_grow(growth, id)
	assert_eq(growth.cost("spiked_shell"), 25 + 4 * 2)


func test_the_price_stays_at_the_last_cost_after_five_traits() -> void:
	var growth := _walker()
	for id: String in ["big_eyes", "warm_spots", "eyestalks", "eight_eyes", "third_eye"]:
		_grow(growth, id)
	assert_eq(growth.cost("hawk_sight"), 25 + 5 * 2)


func test_replaced_traits_still_count_for_the_cost() -> void:
	var growth := _walker()
	for id: String in ["big_eyes", "night_eyes", "star_sight"]:
		_grow(growth, id)
	assert_eq(growth.held().size(), 2)
	assert_eq(growth.cost("warm_spots"), 16 + 3 * 2)


# A trait is never shed.


func test_a_trait_is_never_shed() -> void:
	var growth := _walker()
	_grow(growth, "thick_plates")
	assert_eq(growth.shed("body"), 0)
	assert_eq(growth.held(), ["thick_plates"] as Array[String])
	assert_eq(growth.closed_by("thick_plates"), [] as Array[String])


# The height of a tree.


func test_the_height_is_one_level_for_every_two_traits_held() -> void:
	var growth := _walker()
	assert_eq(growth.height("body"), 0)
	_grow(growth, "thick_plates")
	assert_eq(growth.height("body"), 1)
	_grow(growth, "quills")
	assert_eq(growth.height("body"), 1)
	_grow(growth, "long_neck")
	assert_eq(growth.height("body"), 2)
	assert_eq(growth.height("senses"), 0)
	assert_eq(growth.held_at("body", 2), "quills")


func test_the_height_counts_only_held_traits_and_stops_at_five() -> void:
	var growth := _walker()
	for id: String in ["big_eyes", "night_eyes", "star_sight"]:
		_grow(growth, id)
	assert_eq(growth.height("senses"), 1)
	for id: String in ["warm_spots", "eyestalks", "big_ears", "drum_skin", "wide_nostrils"]:
		_grow(growth, id)
	for id: String in ["long_whiskers", "glow_spots", "deep_call", "forked_tongue"]:
		_grow(growth, id)
	assert_eq(growth.height("senses"), 5)


# The Spark of Mind.


func test_the_spark_has_four_trait_needs_and_its_points() -> void:
	var needs := _walker().spark_needs(420)
	var texts: Array[String] = []
	for need: Dictionary in needs:
		texts.append(need["text"])
	assert_eq(
		texts,
		(
			["Something to hold with", "Four senses", "A late sense", "A late energy", "420 EP"]
			as Array[String]
		)
	)
	assert_eq(needs[0]["met"], false)
	assert_eq(needs[1]["progress"], "0 of 4")
	assert_eq(needs[4]["met"], true)


func test_a_held_trait_meets_a_spark_need() -> void:
	var growth := _walker()
	_grow(growth, "stubby_legs")
	_grow(growth, "sucker_arms", "front")
	var hold: Dictionary = growth.spark_needs(0)[0]
	assert_eq(hold["met"], true)
	assert_eq(hold["progress"], "Sucker Arms held")


# names_giving().


func test_names_giving_lists_the_open_traits_with_the_ability() -> void:
	var growth := _walker()
	_grow(growth, "stubby_legs")
	var names := growth.names_giving(["hold"], "")
	assert_true(names.has("Sucker Arms"), str(names))
	assert_true(names.has("Climbing Hooks"), str(names))
	assert_true(not names.has("Tool Hands"), str(names))


func test_names_giving_names_the_end_of_the_way_when_nothing_open_gives_it() -> void:
	var growth := _walker()
	var way := growth.way_to(["late_energy"] as Array[String])
	var last := PartTraits.trait_by_id(way.back())["name"] as String
	assert_eq(growth.names_giving(["late_energy"], ""), [last] as Array[String])


func test_giving_marks_a_way_that_goes_on_after_the_named_traits() -> void:
	var growth := _walker()
	var way := growth.way_to(["late_energy"] as Array[String])
	assert_true(way.size() > PartGrowth.MOST_NAMED, "a long way: %s" % [way])
	var giving := growth.giving(["late_energy"], "")
	assert_eq(giving["ids"], way.slice(0, PartGrowth.MOST_NAMED), "the first traits")
	assert_true(giving["way"], "a way")
	assert_true(giving["more"], "more to grow after them")
	var short := growth.giving(["hold"], "")
	assert_true(not short["more"], "nothing more on a short way")


# way_to().


func test_way_to_finds_the_shortest_way_and_changes_nothing() -> void:
	var growth := _walker()
	_grow(growth, "stubby_legs")
	var way := growth.way_to(["hold"] as Array[String])
	assert_eq(way.size(), 1)
	assert_true((PartTraits.trait_by_id(way[0])["abilities"] as Array).has("hold"))
	assert_eq(growth.held(), ["stubby_legs"] as Array[String])
	assert_eq(growth.limbs(), {"front": "stubby_legs", "back": "stubby_legs"})


func test_way_to_a_late_energy_ends_in_one() -> void:
	var growth := _walker()
	var way := growth.way_to(["late_energy"] as Array[String])
	assert_true(not way.is_empty())
	assert_true((PartTraits.trait_by_id(way.back())["abilities"] as Array).has("late_energy"))
	assert_eq(growth.held(), [] as Array[String])


func test_way_to_is_quick_from_an_animal_with_ten_traits() -> void:
	var growth := _walker()
	var ten: Array[String] = [
		"stubby_legs",
		"thick_plates",
		"quills",
		"long_neck",
		"big_eyes",
		"big_ears",
		"wide_nostrils",
		"grazing_mouth",
		"long_gut",
		"slow_burn",
	]
	for id: String in ten:
		_grow(growth, id)
	assert_eq(growth.held().size(), 10)
	var start := Time.get_ticks_msec()
	growth.way_to(["late_sense"] as Array[String])
	var took := Time.get_ticks_msec() - start
	assert_true(took < WAY_MS, "way_to took %d ms" % took)


# Something can always grow.


func test_something_can_grow_until_the_spark_traits_are_met_on_every_planet() -> void:
	var start := Time.get_ticks_msec()
	var stuck: Array[String] = []
	var index := 0
	for plan: String in PLANS:
		for dials: Dictionary in PartPlanets.all():
			var rng := SeedRng.new(SeedRng.derive(WALK_SEED + index, WALK_LABEL))
			var problem := _walk(PartGrowth.new(plan, dials), rng)
			if problem != "":
				stuck.append(
					"%s on planet %d: %s" % [plan, index % PartPlanets.all().size(), problem]
				)
			index += 1
	assert_eq(stuck, [] as Array[String])
	var took := Time.get_ticks_msec() - start
	assert_true(took < WALK_MS, "the walk took %d ms" % took)


## Grows random traits for a while, then heads for each Spark need. Returns what went
## wrong, or "".
func _walk(growth: PartGrowth, rng: SeedRng) -> String:
	for step: int in MAX_STEPS:
		if _spark_traits_met(growth):
			return ""
		var open := _all_choices(growth)
		if open.is_empty():
			return "nothing open after %s" % [growth.held()]
		var pick: Dictionary = (
			rng.pick(open) if step < RANDOM_STEPS else _toward_spark(growth, open)
		)
		if pick.is_empty():
			return "no way to the Spark from %s" % [growth.held()]
		growth.take(pick["id"], growth.cost(pick["id"], pick["part"]), pick["part"])
	return "" if _spark_traits_met(growth) else "not there after %d steps" % MAX_STEPS


func _toward_spark(growth: PartGrowth, open: Array[Dictionary]) -> Dictionary:
	if _senses_held(growth) < 4:
		for choice: Dictionary in open:
			if PartTraits.tree_of(choice["part"]) == "senses" and choice["replaces"] == "":
				return choice
	var needs := growth.spark_needs(0)
	for ability: String in SPARK_NEED_OF:
		if needs[SPARK_NEED_OF[ability]]["met"]:
			continue
		var way := growth.way_to([ability] as Array[String])
		for choice: Dictionary in open:
			if not way.is_empty() and choice["id"] == way[0]:
				return choice
	return {}


func _spark_traits_met(growth: PartGrowth) -> bool:
	var needs := growth.spark_needs(0)
	for index: int in 4:
		if not needs[index]["met"]:
			return false
	return true


func _senses_held(growth: PartGrowth) -> int:
	var count := 0
	for id: String in growth.held():
		if PartTraits.trait_by_id(id)["tree"] == "senses":
			count += 1
	return count


func _all_choices(growth: PartGrowth) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for tree: String in TREES:
		found.append_array(growth.choices(tree))
	return found


func _walker() -> PartGrowth:
	return PartGrowth.new("walker", PartPlanets.middle())


func _grow(growth: PartGrowth, id: String, part: String = "") -> void:
	var choice := _choice(growth, id, part)
	assert_true(not choice.is_empty(), "%s is open" % id)
	if not choice.is_empty():
		growth.take(id, growth.cost(id, choice["part"]), choice["part"])


## The open choice of the trait, on the part if one is given, or empty.
func _choice(growth: PartGrowth, id: String, part: String = "") -> Dictionary:
	for choice: Dictionary in _all_choices(growth):
		if choice["id"] == id and (part == "" or choice["part"] == part):
			return choice
	return {}


func _ids_on(growth: PartGrowth, part: String) -> Array[String]:
	var ids: Array[String] = []
	for choice: Dictionary in _all_choices(growth):
		if choice["part"] == part:
			ids.append(choice["id"])
	return ids


func _sum_stats(ids: Array[String]) -> Dictionary:
	var sums := {}
	for id: String in ids:
		var changes := PartTraits.stats(id)
		for stat: String in changes:
			sums[stat] = sums.get(stat, 0) + changes[stat]
	return sums
