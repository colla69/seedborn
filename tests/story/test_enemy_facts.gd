## Issue #668: on the three trees, an answer to the danger "hunters" in a land wards off
## the predators of that land, and of no other.
extends "res://tests/test_case.gd"

const EnemyFacts := preload("res://src/story/enemy_facts.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const Games := preload("res://tests/game/three_tree_screen_games.gd")

const WARDED := "predator_warded"


func test_a_hunters_answer_wards_off_the_predators_of_its_own_land_only() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	Games.grow(game, "body", 1)
	var home: int = game.start_region
	_put_predators(game, home)
	var elsewhere := Games.settle_elsewhere(game)
	var answer: String = ThreeTrees.answer("hunters", "body", 1)["id"]
	assert_true(not _warded(game, home), "nothing taken yet")
	Games.bring(game, elsewhere, "hunters", ["hunters"])
	assert_true(game.three.unlock(game, answer, elsewhere), "answer in " + elsewhere)
	assert_true(not _warded(game, home), "an answer in another land")
	var home_biome := Games.home_biome(game)
	Games.bring(game, home_biome, "hunters", ["hunters"])
	assert_true(game.three.unlock(game, answer, home_biome), "answer at home")
	assert_true(_warded(game, home), "an answer in its own land")


static func _warded(game: RefCounted, region: int) -> bool:
	return EnemyFacts.holds(WARDED, game, region, {}, {})


## Predators in the region, of the first kind the world has, when it has none yet.
static func _put_predators(game: RefCounted, region: int) -> void:
	if not game.predators.has(region):
		var kind: String = game.predator_kinds.keys()[0]
		game.predators[region] = {"kind": kind, "count": 10}
