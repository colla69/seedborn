extends "res://tests/test_case.gd"

const TraitStats := preload("res://src/evolution/trait_stats.gd")
const GameState := preload("res://src/game/game_state.gd")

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


func test_two_games_from_the_same_seed_give_the_same_changes() -> void:
	var first := GameState.new_game(7, true)
	var second := GameState.new_game(7, true)
	assert_eq(_changes_of(first.species_traits()), _changes_of(second.species_traits()))
	assert_eq(_changes_of(first.trait_entries), _changes_of(second.trait_entries))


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


func _changes_of(traits: Array) -> Array:
	return traits.map(
		func(entry: Dictionary) -> Array: return [entry["id"], entry.get(TraitStats.FIELD, {})]
	)
