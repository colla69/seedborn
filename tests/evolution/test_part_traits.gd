extends "res://tests/test_case.gd"

const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const PartPlanets := preload("res://tests/evolution/part_planets.gd")

const PLANS: Array[String] = ["walker", "coil", "star", "bell"]
const NEW_ABILITIES: Array[String] = ["dig", "hold", "late_sense", "late_energy"]
const ID_NEEDS: Array[String] = ["gut", "food", "front", "back"]


func test_every_id_the_data_names_exists() -> void:
	var missing: Array[String] = []
	for entry: Dictionary in PartTraits.all():
		for source: String in entry["from"]:
			if source != PartTraits.EVERYONE and PartTraits.trait_by_id(source).is_empty():
				missing.append("%s from %s" % [entry["id"], source])
		_missing_in_needs(entry.get("needs", {}), entry["id"], missing)
	for family: Array in PartTraits.swaps():
		for id: String in family:
			if PartTraits.trait_by_id(id).is_empty():
				missing.append("swap %s" % id)
	for plan: String in PLANS:
		for id: String in PartTraits.starts(plan)["first"] + PartTraits.starts(plan)["more"]:
			if PartTraits.trait_by_id(id).is_empty():
				missing.append("%s plan %s" % [plan, id])
	assert_eq(missing, [] as Array[String])


func test_ids_and_names_are_unique() -> void:
	var ids := {}
	var names := {}
	for entry: Dictionary in PartTraits.all():
		ids[entry["id"]] = true
		names[entry["name"]] = true
	assert_eq(ids.size(), PartTraits.all().size())
	assert_eq(names.size(), PartTraits.all().size())


func test_every_stat_and_ability_is_one_the_game_knows() -> void:
	var stats := TraitStats.ids()
	var known := _known_abilities()
	var unknown: Array[String] = []
	for entry: Dictionary in PartTraits.all():
		for stat: String in [entry["up"], entry["down"]]:
			if not stats.has(stat):
				unknown.append("%s stat %s" % [entry["id"], stat])
		if entry["also"] != "" and not stats.has(entry["also"]):
			unknown.append("%s stat %s" % [entry["id"], entry["also"]])
		for ability: String in entry["abilities"]:
			if not known.has(ability):
				unknown.append("%s ability %s" % [entry["id"], ability])
	assert_eq(unknown, [] as Array[String])


func test_every_trait_can_be_reached_from_an_animal_with_no_traits() -> void:
	var reached := {}
	for dials: Dictionary in PartPlanets.all():
		# A planet that lets no missing trait grow cannot add one, so it is skipped.
		if not _lets_a_missing_trait_grow(dials, reached):
			continue
		for plan: String in PLANS:
			for id: String in PartGrowth.new(plan, dials).reachable():
				reached[id] = true
	var never: Array[String] = []
	for entry: Dictionary in PartTraits.all():
		if not reached.has(entry["id"]):
			never.append(entry["id"])
	assert_eq(never, [] as Array[String])


func _lets_a_missing_trait_grow(dials: Dictionary, reached: Dictionary) -> bool:
	for entry: Dictionary in PartTraits.all():
		var planet: Dictionary = entry.get("needs", {}).get("planet", {})
		if not reached.has(entry["id"]) and Conditions.meets(dials, planet):
			return true
	return false


func test_a_trait_open_to_every_animal_raises_less_and_lowers_less() -> void:
	assert_eq(PartTraits.stats("stubby_legs"), {"hardiness": 2, "speed": -1})
	assert_eq(PartTraits.stats("strong_legs"), {"speed": 4, "strength": 1, "hardiness": -1})
	assert_eq(PartTraits.stats("fins"), {"speed": 2, "fertility": 1, "strength": -1})


func test_in_the_deep_caves_light_food_wings_and_eyes_without_dark_are_useless() -> void:
	var useless: Array[String] = ["sun_skin", "gliding_folds", "sky_wings", "big_eyes"]
	var useful: Array[String] = ["garden_back", "night_eyes", "fins", "sucker_arms"]
	for id: String in useless:
		assert_true(PartTraits.is_useless_in(id, PartTraits.DEEP_CAVES), id)
		assert_true(not PartTraits.is_useless_in(id, "plains"), "%s on the plains" % id)
	for id: String in useful:
		assert_true(not PartTraits.is_useless_in(id, PartTraits.DEEP_CAVES), id)


func test_the_parts_and_their_trees() -> void:
	assert_eq(PartTraits.trees(), ["body", "senses", "metabolism"] as Array[String])
	assert_eq(
		PartTraits.parts_of("metabolism"), ["food", "gut", "energy", "breath"] as Array[String]
	)
	assert_eq(
		PartTraits.parts_of("body"), ["front", "back", "skin", "head", "tail"] as Array[String]
	)
	assert_eq(PartTraits.tree_of("breath"), "metabolism")
	assert_eq(PartTraits.tree_of("feelers"), "senses")
	assert_eq(PartTraits.swap_family("fan_ears"), ["big_ears", "turning_ears", "fan_ears"])
	assert_eq(PartTraits.swap_family("third_eye"), [])


func test_the_deep_caves_can_be_reached_by_digging() -> void:
	assert_eq(ThreeTrees.land("deep_caves")["reach"], ["climb", "dig"])


func _missing_in_needs(needs: Dictionary, id: String, missing: Array[String]) -> void:
	for key: String in needs:
		if key == "any_of":
			for option: Dictionary in needs[key]:
				_missing_in_needs(option, id, missing)
		elif ID_NEEDS.has(key):
			for named: String in needs[key]:
				if PartTraits.trait_by_id(named).is_empty():
					missing.append("%s needs %s" % [id, named])


func _known_abilities() -> Array[String]:
	var known: Array[String] = NEW_ABILITIES.duplicate()
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for entry: Dictionary in path["traits"]:
				known.append_array(entry["abilities"])
	for entry: Dictionary in ThreeTrees.answers():
		known.append_array(entry.get("abilities", []))
	for land: Dictionary in ThreeTrees.lands():
		known.append_array(land["reach"])
		known.append_array(land["live"])
	return known
