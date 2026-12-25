extends "res://tests/test_case.gd"

const PlainsGame := preload("res://tests/story/plains_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const Narration := preload("res://src/story/narration.gd")


## On the three trees, a step that lets the species walk into the Plains next door gives
## that land as its reason, so the book can tell the step with the land it opened. The
## trees once noted every step with no reason at all.
func test_a_step_that_opens_a_land_next_door_has_it_as_its_reason() -> void:
	var game := PlainsGame.make()
	assert_true(game != null, "no seed below %d has a step that walks" % PlainsGame.SEEDS)
	var plains := PlainsGame.plains(game)
	assert_true(not game.is_open(plains), "the Plains are closed before the step")
	assert_true(game.unlock(PlainsGame.walk(game)), PlainsGame.walk(game))
	var why: Dictionary = game.narration.record[-1]["why"]
	assert_eq(why.get("opens", Narration.NO_REGION), plains, "the step opened the Plains")
	assert_eq(why.get("opens_name", ""), game._region_names[plains])


## A step that opens no land next door has no land as its reason.
func test_a_step_that_opens_no_land_has_no_land_as_its_reason() -> void:
	var game := PlainsGame.make()
	for open: Dictionary in game.three.open_now(game):
		if open["id"] == PlainsGame.walk(game) or open["biome"] != "":
			continue
		if not ThreeTrees.trait_by_id(open["id"])["abilities"].is_empty():
			continue
		assert_true(game.unlock(open["id"]), open["id"])
		assert_true(not game.narration.record[-1]["why"].has("opens"), open["id"])
		return
	assert_true(false, "no step without abilities to try")
