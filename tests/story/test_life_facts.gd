extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")


## The home biome is open from the start (issue #413): a second land of it is still the
## {home} the story tells, so holding it does not tell "they lived beyond the {home}".
func test_a_second_land_of_the_home_biome_is_not_beyond_the_home() -> void:
	var game := GameState.new_game(42, true)
	var start: int = game.start_region
	var home: String = game.region_map.regions[start]["biome"]
	var same := -1
	var other := -1
	for region: Dictionary in game.region_map.regions:
		if region["id"] == start:
			continue
		if region["biome"] == home and same < 0:
			same = region["id"]
		elif region["biome"] != home and other < 0:
			other = region["id"]
	var narration: RefCounted = game.narration
	game.populations = {start: 10, same: 10}
	assert_true(narration._holds_life_fact("life_confined", game), "still in the home biome")
	assert_true(not narration._holds_life_fact("life_spread_out", game), "not beyond it")
	game.populations[other] = 10
	assert_true(narration._holds_life_fact("life_spread_out", game), "in another biome")
	assert_true(not narration._holds_life_fact("life_confined", game), "no longer confined")
