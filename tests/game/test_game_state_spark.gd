## The Spark of Mind on a real tree: its needs, its cost and the end of chapter 1.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Forms := preload("res://src/game/forms.gd")

const SPARK := TraitCatalog.SPARK_ID
const SPARK_COST := 100


func test_the_spark_costs_100() -> void:
	# Old tree: goes with its code
	assert_eq(GameState.new_game(42, true, false).cost(SPARK), SPARK_COST)


func test_the_spark_asks_for_two_sense_traits_of_tier_three_or_higher() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var senses := _ids(game, func(entry: Dictionary) -> bool: return _counts(entry, "sense"))
	var low_sense := _ids(
		game,
		func(entry: Dictionary) -> bool:
			return entry["kind"] == "sense" and int(entry["tier"]) < TraitCatalog.NEEDS_KIND_TIER
	)
	assert_true(senses.size() >= 2 and not low_sense.is_empty(), "the tree has sense traits")
	game.unlocked.append_array([low_sense[0], senses[0]])
	assert_eq(_kind_line(game), {"text": _kind_text(1), "met": false})
	game.unlocked.append(senses[1])
	assert_eq(_kind_line(game), {"text": _kind_text(2), "met": true})


func test_a_body_trait_does_not_count_for_the_spark() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var bodies := _ids(game, func(entry: Dictionary) -> bool: return _counts(entry, "body"))
	game.unlocked.append_array(bodies.slice(0, 2))
	assert_eq(Forms.held_of_kind(game, "sense"), 0)


func test_the_spark_unlocks_after_one_tier_five_trait_and_two_sense_traits() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var senses := _ids(game, func(entry: Dictionary) -> bool: return _counts(entry, "sense"))
	var top: Array = game.tree.filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == TraitCatalog.SPARK_TIER - 1
	)
	game.unlocked.append_array([top[0]["id"], senses[0], senses[1]])
	game.evolution_points = SPARK_COST
	assert_true(not game.chapter_done(), "chapter 1 goes on before the Spark")
	assert_eq(game.can_unlock(SPARK), "")
	assert_true(game.unlock(SPARK), "the Spark unlocks")
	assert_eq(game.evolution_points, 0)
	assert_true(game.chapter_done(), "the Spark ends chapter 1")


static func _counts(entry: Dictionary, kind: String) -> bool:
	return (
		entry["kind"] == kind
		and int(entry["tier"]) >= TraitCatalog.NEEDS_KIND_TIER
		and int(entry["tier"]) < TraitCatalog.SPARK_TIER
	)


static func _ids(game: RefCounted, wanted: Callable) -> Array:
	return game.tree.filter(wanted).map(func(entry: Dictionary) -> String: return entry["id"])


static func _kind_text(held: int) -> String:
	return "Hold 2 sense traits of tier 3 or higher (you hold %d)" % held


static func _kind_line(game: RefCounted) -> Dictionary:
	return game.requirements(SPARK)[1]
