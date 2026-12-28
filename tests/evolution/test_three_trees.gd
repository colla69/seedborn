# gdlint: disable=max-public-methods
extends "res://tests/test_case.gd"

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const RequiresCheck := preload("res://src/evolution/requires_check.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")

const Planet := preload("res://src/world/planet.gd")

const PATH_TRAITS := 180
const PART_TRAITS := "res://data/part_traits.json"
## The paths that need a rock in the ground: tree, path, rock.
const ROCK_PATHS: Array = [
	["body", "shards", "crystal"],
	["body", "roots", "carbon"],
	["body", "weaver", "silicon"],
	["senses", "compass", "iron"],
	["metabolism", "spark", "copper"],
	["metabolism", "brew", "sulfur"],
]
const ANSWERS := 30
const ABILITIES: Array[String] = [
	"walk",
	"climb",
	"swim",
	"glide",
	"fly_few",
	"fly_far",
	"dark",
	"light",
	"frugal",
	"warm",
	"heatproof",
	"thin_air",
	"dig",
]
const ORDERS_OF_THREE := 6
const SEEDS := 50
const MANY_SEEDS := 200
const WATER_WORLD := {
	"temperature": 2,
	"light": 2,
	"gravity": 3,
	"radiation": 2,
	"atmosphere": 2,
	"liquid": "water",
	"geology": ["iron", "carbon"],
}
## The paths of light and radiation: what a planet that meets the need changes in
## WATER_WORLD, then what one that does not changes, where three other paths still fit.
const PLANET_PATHS := {
	"regrower": [{"radiation": 4}, {"radiation": 1}],
	"glow": [{"light": 0}, {"light": 3}],
	"prism": [{"light": 4}, {"light": 1}],
	"rot": [{"light": 1, "liquid": "none"}, {"light": 2, "liquid": "none"}],
	"ray_eater": [{"radiation": 3, "liquid": "none"}, {"radiation": 2, "liquid": "none"}],
}


func test_counts_of_traits_and_answers() -> void:
	assert_eq(_path_traits().size(), PATH_TRAITS)
	assert_eq(ThreeTrees.answers().size(), ANSWERS)


func test_names_and_ids_all_differ_and_ids_are_snake_case_names() -> void:
	var everything: Array = _path_traits() + ThreeTrees.answers()
	var ids := {}
	var names := {}
	for entry: Dictionary in everything:
		ids[entry["id"]] = true
		names[entry["name"]] = true
		assert_eq(entry["id"], String(entry["name"]).to_lower().replace(" ", "_"))
	assert_eq(ids.size(), PATH_TRAITS + ANSWERS)
	assert_eq(names.size(), PATH_TRAITS + ANSWERS)


## The traits of the body's parts take names that answers had, such as Night Eyes, so both
## can live in one game only while no answer keeps such an id or name.
func test_no_answer_shares_an_id_or_name_with_a_part_trait() -> void:
	var parts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PART_TRAITS))
	var ids := {}
	var names := {}
	for part_trait: Dictionary in parts["traits"]:
		ids[part_trait["id"]] = true
		names[part_trait["name"]] = true
	assert_true(ids.has("night_eyes"), "the part traits are read")
	for answer: Dictionary in ThreeTrees.answers():
		assert_true(not ids.has(answer["id"]), "a part trait has the id %s" % answer["id"])
		assert_true(not names.has(answer["name"]), "a part trait has the name %s" % answer["name"])


func test_stats_and_abilities_are_known() -> void:
	var stats := _ids_in("res://data/stats.json")
	for entry: Dictionary in _path_traits():
		for key: String in ["up", "also", "down"]:
			assert_true(stats.has(entry[key]), "%s: %s" % [entry["id"], entry[key]])
		_assert_abilities(entry["id"], entry["abilities"])
	for entry: Dictionary in ThreeTrees.answers():
		assert_true(stats.has(entry["up"]), "%s: %s" % [entry["id"], entry["up"]])
		_assert_abilities(entry["id"], entry["abilities"])
	for entry: Dictionary in ThreeTrees.lands():
		_assert_abilities(entry["biome"], entry["reach"])
		_assert_abilities(entry["biome"], entry["live"])


func test_every_biome_has_one_land_and_every_danger_is_known() -> void:
	var biomes := _ids_in("res://data/biomes.json")
	var lands := {}
	for entry: Dictionary in ThreeTrees.lands():
		assert_true(biomes.has(entry["biome"]), entry["biome"])
		lands[entry["biome"]] = true
		assert_true(
			entry["danger"] == ThreeTrees.NO_DANGER or _danger_ids().has(entry["danger"]),
			entry["biome"]
		)
	assert_eq(lands.size(), biomes.size())
	for entry: Dictionary in ThreeTrees.answers():
		assert_true(_danger_ids().has(entry["danger"]), entry["id"])


func test_every_event_belongs_to_one_known_danger() -> void:
	var events := _ids_in("res://data/events.json")
	var seen := {}
	for entry: Dictionary in ThreeTrees.dangers():
		for event_id: String in entry["events"]:
			assert_true(events.has(event_id), event_id)
			assert_true(not seen.has(event_id), "%s is in two dangers" % event_id)
			seen[event_id] = true


func test_planet_needs_are_valid_conditions() -> void:
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			if path.has("planet"):
				assert_eq(RequiresCheck.check(path["id"], path["planet"]), [] as Array[String])
			for entry: Dictionary in path["traits"]:
				if entry.has("planet"):
					assert_eq(
						RequiresCheck.check(entry["id"], entry["planet"]), [] as Array[String]
					)


func test_lookups() -> void:
	var hands: Dictionary = ThreeTrees.trait_by_id("tool_hands")
	assert_eq([hands["tree"], hands["path"], hands["step"]], ["body", "hands", 4])
	assert_eq(ThreeTrees.trait_at("body", "water_and_air", 5)["id"], "sky_wings")
	assert_eq(ThreeTrees.trait_at("metabolism", "stores", 1)["id"], "stone_gut")
	assert_eq(ThreeTrees.answer("cold", "metabolism", 2)["id"], "lava_belly")
	assert_eq(ThreeTrees.trait_by_id("lava_belly")["level"], 2)
	assert_eq(ThreeTrees.land("deep_caves")["danger"], "hunters")
	assert_eq(ThreeTrees.danger_of_event("quake"), "storm")
	assert_eq(ThreeTrees.danger_of_event("no_such_event"), ThreeTrees.NO_DANGER)


func test_stat_numbers_follow_the_step() -> void:
	assert_eq(ThreeTrees.stats("strong_legs"), {"speed": 2, "strength": 1, "hardiness": -1})
	assert_eq(ThreeTrees.stats("tool_hands"), {"cunning": 5, "strength": 1, "toughness": -4})
	assert_eq(ThreeTrees.stats("winter_down"), {"toughness": ThreeTrees.ANSWER_PER_LEVEL})
	assert_eq(ThreeTrees.stats("deep_down"), {"toughness": ThreeTrees.ANSWER_PER_LEVEL})


func test_a_trait_that_sees_raises_senses_and_does_not_lower_them() -> void:
	var seeing := 0
	for entry: Dictionary in _path_traits():
		if not ThreeTreeWords.does(entry["id"]).begins_with("Sees"):
			continue
		seeing += 1
		var raised: Array[String] = [entry["up"], entry["also"]]
		assert_true(raised.has("senses"), "%s raises %s" % [entry["name"], raised])
		assert_true(entry["down"] != "senses", entry["name"] + " lowers Senses")
	assert_true(seeing >= 4, "%d traits see" % seeing)


func test_trait_needs_decide_what_grows() -> void:
	var dry := WATER_WORLD.duplicate()
	dry["liquid"] = "none"
	assert_true(ThreeTrees.can_grow("fins", WATER_WORLD))
	assert_true(not ThreeTrees.can_grow("fins", dry))
	assert_true(ThreeTrees.can_grow("four_wings", WATER_WORLD))
	assert_true(not ThreeTrees.can_grow("sky_wings", WATER_WORLD), "gravity 3 is too strong")
	assert_true(ThreeTrees.can_grow("strong_legs", dry))


func test_sight_sun_and_wings_are_useless_in_deep_caves() -> void:
	for id: String in [
		"big_eyes", "star_sight", "sun_skin", "gliding_fins", "four_wings", "sky_wings"
	]:
		assert_true(ThreeTrees.is_useless_in(id, "deep_caves"), id)
		assert_true(not ThreeTrees.is_useless_in(id, "plains"), id)
	for id: String in ["fins", "sucker_arms", "big_ears", "hunter_gut"]:
		assert_true(not ThreeTrees.is_useless_in(id, "deep_caves"), id)


## Only a pool of exactly three paths always deals the same three, so only such a tree
## must show all six orders. The made-up tree keeps the check once the pools grow.
func test_seeds_give_every_order_of_the_paths() -> void:
	var tree_list: Array = [_tree(["n1"], ["a1", "a2"], [])]
	for tree: Dictionary in ThreeTrees.trees():
		if tree["paths"].size() == ThreeTrees.PATHS_PER_TREE:
			tree_list.append(tree)
	var orders := {}
	for paths_seed: int in range(1, SEEDS + 1):
		var dealt := ThreeTrees.deal_from(tree_list, paths_seed, WATER_WORLD)
		for tree: Dictionary in tree_list:
			var order: Array = dealt[tree["id"]]
			assert_eq(order.size(), ThreeTrees.PATHS_PER_TREE)
			orders["%s:%s" % [tree["id"], ",".join(order)]] = true
	assert_eq(orders.size(), tree_list.size() * ORDERS_OF_THREE)


func test_every_tree_deals_three_paths_of_its_pool() -> void:
	for paths_seed: int in range(1, SEEDS + 1):
		var dealt := ThreeTrees.deal(paths_seed, WATER_WORLD)
		for tree: Dictionary in ThreeTrees.trees():
			var pool: Array = tree["paths"].map(func(path: Dictionary) -> String: return path["id"])
			var order: Array = dealt[tree["id"]]
			assert_eq(order.size(), ThreeTrees.PATHS_PER_TREE)
			for id: String in order:
				assert_true(pool.has(id) and order.count(id) == 1, "%s: %s" % [tree["id"], order])


func test_the_same_seed_deals_the_same_paths() -> void:
	assert_eq(ThreeTrees.deal(7, WATER_WORLD), ThreeTrees.deal(7, WATER_WORLD))


func test_two_paths_that_need_the_planet_come_first() -> void:
	var tree := _tree(["n1", "n2", "n3"], ["a1", "a2"], ["u1"])
	var seen := {}
	for paths_seed: int in range(1, MANY_SEEDS + 1):
		var order: Array = ThreeTrees.deal_from([tree], paths_seed, WATER_WORLD)["test"]
		assert_eq(order.size(), ThreeTrees.PATHS_PER_TREE)
		assert_true(_count_starting(order, "n") >= ThreeTrees.NATIVE_PATHS, str(order))
		assert_true(not order.has("u1"), str(order))
		for id: String in order:
			seen[id] = true
	for id: String in ["n1", "n2", "n3", "a1", "a2"]:
		assert_true(seen.has(id), "%s is never dealt" % id)


func test_paths_that_grow_anywhere_fill_up_when_few_need_the_planet() -> void:
	var tree := _tree(["n1"], ["a1", "a2", "a3"], ["u1", "u2"])
	for paths_seed: int in range(1, MANY_SEEDS + 1):
		var order: Array = ThreeTrees.deal_from([tree], paths_seed, WATER_WORLD)["test"]
		assert_true(order.has("n1"), str(order))
		assert_eq(_count_starting(order, "a"), 2, str(order))


func test_paths_whose_need_is_not_met_fill_up_when_few_fit() -> void:
	var tree := _tree([], ["a1"], ["u1", "u2", "u3"])
	for paths_seed: int in range(1, MANY_SEEDS + 1):
		var order: Array = ThreeTrees.deal_from([tree], paths_seed, WATER_WORLD)["test"]
		assert_true(order.has("a1"), str(order))
		assert_eq(_count_starting(order, "u"), 2, str(order))


func test_each_rock_path_is_dealt_where_its_rock_lies_and_not_elsewhere() -> void:
	for path: Array in ROCK_PATHS:
		var tree_id: String = path[0]
		var path_id: String = path[1]
		var rock: String = path[2]
		var home := WATER_WORLD.duplicate()
		home["light"] = 1
		home["geology"] = [rock]
		# At home, no other planet path of the tree may fit too: heavy gravity lets Crust and
		# Tremor fit, Current and Sieve need water, and for Metabolism a dry land would let
		# the stores fit.
		home["gravity"] = 2
		if tree_id == "senses":
			home["liquid"] = "none"
		elif tree_id == "metabolism":
			home["liquid"] = "methane"
		# Elsewhere, three other paths of the tree fit: the sea for Body, the sun and the
		# dry land for Metabolism, and Senses has three that grow anywhere.
		var elsewhere := WATER_WORLD.duplicate()
		elsewhere["geology"] = Planet.MATERIALS.filter(func(m: String) -> bool: return m != rock)
		if tree_id == "metabolism":
			elsewhere["liquid"] = "none"
		for paths_seed: int in range(1, SEEDS + 1):
			var at_home: Array = ThreeTrees.deal(paths_seed, home)[tree_id]
			assert_true(at_home.has(path_id), "%s on %s: %s" % [path_id, rock, at_home])
			var away: Array = ThreeTrees.deal(paths_seed, elsewhere)[tree_id]
			assert_true(not away.has(path_id), "%s without %s: %s" % [path_id, rock, away])


## Every path with a planet need, such as Drifter or Breath, is dealt on a planet that
## meets the need, and never on one that does not while three other paths fit it. Wet and
## dry worlds with normal and thin air are tried, so that each path has a planet of the
## second kind: in the Metabolism tree, few paths fit any one world.
func test_a_path_with_a_planet_need_is_dealt_only_where_the_need_is_met() -> void:
	var worlds: Array[Dictionary] = []
	for liquid: String in ["water", "none"]:
		for atmosphere: int in [2, 1]:
			var world := WATER_WORLD.duplicate()
			world["liquid"] = liquid
			world["atmosphere"] = atmosphere
			worlds.append(world)
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			if not path.has("planet"):
				continue
			var met := _planet_for(WATER_WORLD, path["planet"], true)
			assert_true(Conditions.meets(met, path["planet"]), "%s: met" % path["id"])
			assert_true(_ever_dealt(tree["id"], path["id"], met), "%s is never dealt" % path["id"])
			var checked := false
			for world: Dictionary in worlds:
				var unmet := _planet_for(world, path["planet"], false)
				assert_true(not Conditions.meets(unmet, path["planet"]), "%s: unmet" % path["id"])
				if _fitting_paths(tree, unmet) >= ThreeTrees.PATHS_PER_TREE:
					checked = true
					assert_true(
						not _ever_dealt(tree["id"], path["id"], unmet),
						"%s is dealt where it cannot live" % path["id"]
					)
			assert_true(checked, "%s has no planet without it where enough fit" % path["id"])


## world with each dial of the need set to just meet it, or to just miss it.
func _planet_for(world: Dictionary, need: Dictionary, meet: bool) -> Dictionary:
	var planet := world.duplicate()
	for dial: String in need:
		var condition: Dictionary = need[dial]
		if condition.has("in"):
			var options: Array = condition["in"]
			planet[dial] = options[0] if meet else _liquid_not_in(options)
		elif condition.has("any"):
			var rocks: Array = condition["any"]
			planet[dial] = (
				[rocks[0]]
				if meet
				else Planet.MATERIALS.filter(func(m: String) -> bool: return not rocks.has(m))
			)
		elif condition.has("min"):
			planet[dial] = int(condition["min"]) - (0 if meet else 1)
		elif condition.has("max"):
			planet[dial] = int(condition["max"]) + (0 if meet else 1)
	return planet


func _liquid_not_in(options: Array) -> String:
	for liquid: String in ["water", "ammonia", "methane", "molten_rock", "none"]:
		if not options.has(liquid):
			return liquid
	return ""


func _ever_dealt(tree_id: String, path_id: String, planet: Dictionary) -> bool:
	for paths_seed: int in range(1, SEEDS + 1):
		var order: Array = ThreeTrees.deal(paths_seed, planet)[tree_id]
		if order.has(path_id):
			return true
	return false


## Each sea path is dealt on a planet with its sea, and kept out where enough others fit.
func test_each_sea_path_is_dealt_only_where_its_sea_is() -> void:
	var checked := {}
	for liquid: String in ["water", "ammonia", "methane", "molten_rock", "none"]:
		var planet := WATER_WORLD.duplicate()
		planet["liquid"] = liquid
		planet["gravity"] = 2
		var seen := {}
		for paths_seed: int in range(1, SEEDS + 1):
			var dealt := ThreeTrees.deal(paths_seed, planet)
			for tree_id: String in dealt:
				for id: String in dealt[tree_id]:
					seen[id] = true
		for tree: Dictionary in ThreeTrees.trees():
			var fitting := 0
			for path: Dictionary in tree["paths"]:
				if Conditions.meets(planet, path.get("planet", {})):
					fitting += 1
			for path: Dictionary in tree["paths"]:
				if not path.has("planet"):
					continue
				var id: String = path["id"]
				if Conditions.meets(planet, path["planet"]):
					assert_true(seen.has(id), "%s is never dealt on %s" % [id, liquid])
					checked[id + "/met"] = true
				elif fitting >= ThreeTrees.PATHS_PER_TREE:
					assert_true(not seen.has(id), "%s is dealt on %s" % [id, liquid])
					checked[id + "/unmet"] = true
	for id: String in ["current", "sieve", "bitter_blood", "skimmer", "lava_swimmer", "digger"]:
		assert_true(checked.has(id + "/met"), "%s is dealt where it fits" % id)
		assert_true(checked.has(id + "/unmet"), "%s is kept out where it does not" % id)


## Each path of cold and heat comes on a planet that meets its need, and never on one
## that does not while three other paths of its tree fit.
func test_the_paths_of_cold_and_heat_come_only_where_their_temperature_fits() -> void:
	var cold := WATER_WORLD.duplicate()
	cold["temperature"] = 0
	var hot := WATER_WORLD.duplicate()
	hot["temperature"] = 4
	var cases := {
		"slider": [cold, hot],
		"swarm": [cold, hot],
		"frost": [cold, hot],
		"heat_sight": [hot, cold],
		"ember": [hot, cold],
	}
	for path_id: String in cases:
		var fits: Dictionary = cases[path_id][0]
		var does_not: Dictionary = cases[path_id][1]
		var dealt_where_it_fits := 0
		for paths_seed: int in range(1, SEEDS + 1):
			if _dealt(path_id, ThreeTrees.deal(paths_seed, fits)):
				dealt_where_it_fits += 1
			assert_true(
				not _dealt(path_id, ThreeTrees.deal(paths_seed, does_not)),
				"%s is dealt on temperature %d" % [path_id, does_not["temperature"]]
			)
		assert_true(dealt_where_it_fits > 0, "%s is never dealt where it fits" % path_id)


func _dealt(path_id: String, dealt: Dictionary) -> bool:
	for order: Array in dealt.values():
		if order.has(path_id):
			return true
	return false


func _fitting_paths(tree: Dictionary, planet: Dictionary) -> int:
	var count := 0
	for path: Dictionary in tree["paths"]:
		if Conditions.meets(planet, path.get("planet", {})):
			count += 1
	return count


func test_a_planet_path_is_dealt_only_on_a_planet_that_meets_its_need() -> void:
	for path_id: String in PLANET_PATHS:
		var tree_id: String = _tree_holding(path_id)["id"]
		var met := WATER_WORLD.merged(PLANET_PATHS[path_id][0], true)
		var unmet := WATER_WORLD.merged(PLANET_PATHS[path_id][1], true)
		assert_true(
			_fitting(tree_id, unmet) >= ThreeTrees.PATHS_PER_TREE, "%s: others fit" % path_id
		)
		var dealt := 0
		for paths_seed: int in range(1, SEEDS + 1):
			if ThreeTrees.deal(paths_seed, met)[tree_id].has(path_id):
				dealt += 1
			var without: Array = ThreeTrees.deal(paths_seed, unmet)[tree_id]
			assert_true(not without.has(path_id), "%s on %s" % [path_id, unmet])
		assert_true(dealt > 0, "%s is never dealt on %s" % [path_id, met])


func test_prism_is_useless_in_deep_caves_and_glow_is_not() -> void:
	assert_true(ThreeTrees.is_useless_in("light_weaver", "deep_caves"))
	assert_true(not ThreeTrees.is_useless_in("light_weaver", "plains"))
	assert_true(not ThreeTrees.is_useless_in("light_speech", "deep_caves"))


## How many paths of the tree fit the planet: those that need nothing and those it meets.
func _fitting(tree_id: String, dials: Dictionary) -> int:
	var count := 0
	for tree: Dictionary in ThreeTrees.trees():
		if tree["id"] != tree_id:
			continue
		for path: Dictionary in tree["paths"]:
			if ThreeTrees.Conditions.meets(dials, path.get("planet", {})):
				count += 1
	return count


func _tree_holding(path_id: String) -> Dictionary:
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			if path["id"] == path_id:
				return tree
	return {}


## A tree of the given paths: "native" ones need gravity at least 3, "unmet" ones need
## gravity 0, and the others grow anywhere.
func _tree(native: Array[String], anywhere: Array[String], unmet: Array[String]) -> Dictionary:
	var paths: Array = []
	for id: String in native:
		paths.append({"id": id, "planet": {"gravity": {"min": 3}}, "traits": []})
	for id: String in anywhere:
		paths.append({"id": id, "traits": []})
	for id: String in unmet:
		paths.append({"id": id, "planet": {"gravity": {"max": 0}}, "traits": []})
	return {"id": "test", "paths": paths}


func _count_starting(order: Array, prefix: String) -> int:
	return order.filter(func(id: String) -> bool: return id.begins_with(prefix)).size()


func _path_traits() -> Array:
	var found: Array = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			assert_eq(path["traits"].size(), ThreeTrees.STEPS, path["id"])
			found.append_array(path["traits"])
	return found


func _danger_ids() -> Dictionary:
	var ids := {}
	for entry: Dictionary in ThreeTrees.dangers():
		ids[entry["id"]] = true
	return ids


func _ids_in(path: String) -> Dictionary:
	var ids := {}
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
		ids[entry["id"]] = true
	return ids


func _assert_abilities(label: String, abilities: Array) -> void:
	for ability: String in abilities:
		assert_true(ABILITIES.has(ability), "%s: %s" % [label, ability])
