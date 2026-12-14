extends "res://tests/test_case.gd"

const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const GameState := preload("res://src/game/game_state.gd")

const SEEDS := 30
const SIZES := {1: 6, 2: 8, 3: 8, 4: 6, 5: 4}
const ORDER: Array[String] = [
	"fertility", "strength", "toughness", "stealth", "senses", "speed", "hardiness", "cunning"
]


func test_the_eight_stats_are_in_order_with_a_short_name_and_a_color() -> void:
	assert_eq(TraitStats.ids(), ORDER)
	for stat: Dictionary in TraitStats.all():
		assert_eq(String(stat["short"]).length(), 3, stat["id"])
		assert_true(not String(stat["name"]).is_empty(), stat["id"])
		assert_true(Color.html_is_valid(stat["color"]), stat["id"])


## No weight is zero, and each stat weighs most somewhere (concept, 10 Dec 2026).
func test_every_stat_weighs_in_every_situation_and_most_in_one() -> void:
	for stat: Dictionary in TraitStats.all():
		assert_eq(stat[TraitStats.WEIGHTS].size(), TraitStats.SITUATIONS.size(), stat["id"])
		for situation: String in TraitStats.SITUATIONS:
			var weight := int(stat[TraitStats.WEIGHTS][situation])
			assert_true(
				weight >= TraitStats.LIGHTEST and weight <= TraitStats.HEAVIEST,
				"%s in %s" % [stat["id"], situation]
			)
		assert_true(not TraitStats.weighs_most(stat).is_empty(), stat["id"])


func test_weighs_most_lists_the_heaviest_situations_in_order() -> void:
	var stat := {TraitStats.WEIGHTS: {}}
	for situation: String in TraitStats.SITUATIONS:
		stat[TraitStats.WEIGHTS][situation] = TraitStats.LIGHTEST
	stat[TraitStats.WEIGHTS]["move"] = TraitStats.HEAVIEST
	stat[TraitStats.WEIGHTS]["growth"] = TraitStats.HEAVIEST
	stat[TraitStats.WEIGHTS]["attack"] = 2
	assert_eq(TraitStats.weighs_most(stat), ["growth", "move"] as Array[String])


func test_every_generated_trait_rises_in_a_stat_and_names_only_known_stats() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in TraitGenerator.generate(seed_value, planet, "carbon", [], SIZES):
			_expect_valid_stats(entry, "seed %d" % seed_value)


func test_every_handwritten_trait_but_the_seed_of_life_rises_in_a_stat() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	for entry: Dictionary in catalog.traits:
		if entry["id"] == TraitGenerator.ROOT_ID:
			assert_true(not entry.has(TraitStats.FIELD), "the seed of life has no stats")
		else:
			_expect_valid_stats(entry, "data/traits.json")


func test_armoured_handwritten_traits_raise_toughness_and_keep_speed() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	var armoured: Array[String] = [
		"ironclad",
		"sturdy_frame",
		"geode_body",
		"briar_back",
		"diamond_plates",
		"verdigris_plates",
		"acid_armor",
		"crust_coat",
		"magma_crust",
		"giant_growth"
	]
	for entry: Dictionary in catalog.traits:
		if entry["id"] in armoured:
			var stats: Dictionary = entry[TraitStats.FIELD]
			assert_true(int(stats.get("toughness", 0)) > 0, entry["id"])
			assert_true(int(stats.get("speed", 0)) <= 0, entry["id"])
			armoured.erase(entry["id"])
	assert_eq(armoured, [] as Array[String], "missing from data/traits.json")


func test_a_tier_1_shell_gives_toughness_2_and_speed_minus_2() -> void:
	var shell := _part("shell")
	assert_eq(
		TraitStats.changes(shell, _material("rust"), 1),
		{"strength": 1, "toughness": 2, "speed": -2}
	)
	assert_eq(TraitStats.changes(shell, _material("basalt"), 1), {"toughness": 3, "speed": -2})
	assert_eq(TraitStats.changes(shell, _material("basalt"), 3), {"toughness": 5, "speed": -4})


func test_a_generated_shell_trait_carries_the_stats_of_its_part_and_material() -> void:
	var found := 0
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in TraitGenerator.generate(seed_value, planet, "carbon", [], SIZES):
			if entry["part"] == "shell" and entry["tier"] == 1:
				found += 1
				var bonus := 1 if _material(entry["material"])["up"] == "toughness" else 0
				var stats: Dictionary = entry[TraitStats.FIELD]
				assert_eq(stats["toughness"], 2 + bonus, entry["id"])
				assert_eq(stats["speed"], -2, entry["id"])
	assert_true(found > 0, "no tier 1 shell in %d seeds" % SEEDS)


func test_a_child_gives_back_half_of_each_fall_of_its_parent_rounded_up() -> void:
	assert_eq(
		TraitStats.softened({"toughness": 4, "speed": -3}, {"speed": -2, "senses": -3}),
		{"toughness": 4, "senses": 2, "speed": -2}
	)
	assert_eq(TraitStats.softened({"toughness": 4}, {"toughness": 3}), {"toughness": 4})


## Only in the stats the child changes itself: a fall given back in another stat made the
## stat line too long for a node on the tree screen.
func test_every_generated_child_gives_back_half_of_its_parents_falls_in_its_own_stats() -> void:
	var checked := 0
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var traits := TraitGenerator.generate(seed_value, planet, "carbon", [], SIZES)
		var by_id := {}
		for entry: Dictionary in traits:
			by_id[entry["id"]] = entry
		for entry: Dictionary in traits:
			var parent: Dictionary = by_id.get(entry["after"][0], {})
			if parent.is_empty() or entry.has(TraitCatalog.FUSION):
				continue
			var own := TraitStats.changes(
				_part(entry["part"]), _material(entry["material"]), entry["tier"]
			)
			for id: String in entry[TraitStats.FIELD]:
				assert_true(own.has(id), "%s gives back %s, not its own stat" % [entry["id"], id])
			var parent_stats: Dictionary = parent[TraitStats.FIELD]
			for id: String in ORDER:
				var fall := maxi(-int(parent_stats.get(id, 0)), 0) if own.has(id) else 0
				var expected := int(own.get(id, 0)) + ceili(fall / 2.0)
				assert_eq(int(entry[TraitStats.FIELD].get(id, 0)), expected, entry["id"] + " " + id)
				if fall > 0:
					checked += 1
	assert_true(checked > 0, "no parent with a fall in %d seeds" % SEEDS)


func test_two_games_from_the_same_seed_give_the_same_changes() -> void:
	var first := GameState.new_game(7, true)
	var second := GameState.new_game(7, true)
	assert_eq(_changes_of(first.species_traits()), _changes_of(second.species_traits()))
	assert_eq(_changes_of(first.tree), _changes_of(second.tree))


func test_a_species_starts_at_5_and_adds_its_traits_floored_at_0() -> void:
	var start := TraitStats.of([{"id": "seed_of_life"}])
	for id: String in ORDER:
		assert_eq(start[id], TraitStats.BASE, id)
	var stats := (
		TraitStats
		. of(
			[
				{"stats": {"toughness": 3, "speed": -4}},
				{"stats": {"speed": -3, "senses": 2}},
			]
		)
	)
	assert_eq(stats["toughness"], 8)
	assert_eq(stats["senses"], 7)
	assert_eq(stats["speed"], 0, "5 - 7 stops at 0")
	assert_eq(stats["cunning"], 5)


func test_the_species_and_each_rival_get_their_stats_from_their_traits() -> void:
	var game := GameState.new_game(42, true)
	var species := TraitStats.of(game.species_traits())
	assert_eq(species.keys(), ORDER)
	for index: int in game.rivals.size():
		var traits: Array = game.rival_traits(index)
		var expected := TraitStats.of([])
		for entry: Dictionary in traits:
			for id: String in entry.get(TraitStats.FIELD, {}):
				expected[id] += int(entry[TraitStats.FIELD][id])
		for id: String in ORDER:
			assert_eq(TraitStats.of(traits)[id], maxi(expected[id], 0), "rival %d %s" % [index, id])


func test_the_label_puts_rises_first() -> void:
	assert_eq(TraitStats.label({"speed": -2, "toughness": 3}), "TGH+3 SPD−2")
	assert_eq(TraitStats.label({}), "")


func _expect_valid_stats(entry: Dictionary, where: String) -> void:
	var label := "%s: %s" % [where, entry["id"]]
	var stats: Dictionary = entry.get(TraitStats.FIELD, {})
	assert_true(stats.values().any(func(change: Variant) -> bool: return change > 0), label)
	for id: String in stats:
		assert_true(ORDER.has(id), "%s names unknown stat %s" % [label, id])


func _changes_of(traits: Array) -> Array:
	return traits.map(
		func(entry: Dictionary) -> Array: return [entry["id"], entry.get(TraitStats.FIELD, {})]
	)


func _words() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH))


func _part(id: String) -> Dictionary:
	for kind: String in _words()["parts"]:
		for part: Dictionary in _words()["parts"][kind]:
			if part["id"] == id:
				return part
	return {}


func _material(id: String) -> Dictionary:
	for material: Dictionary in _words()["materials"]:
		if material["id"] == id:
			return material
	return {}
