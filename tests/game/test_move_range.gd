## A move reaches up to MoveRange.MOVE_STEPS hexes over open land no competitor holds;
## a spread still reaches only a neighbour. The tests lay the map out as one line of
## hexes, so a hex's distance is its place in LINE.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const MoveRange := preload("res://src/game/move_range.gd")

## Region 1 is left out: the rival of FightGame lives there.
const LINE: Array[int] = [0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
const CLOSED_BIOME := "closed_for_the_test"


func test_a_move_reaches_a_hex_five_steps_away_with_the_whole_population() -> void:
	var game := _line_game()
	var target: int = LINE[5]
	assert_true(game.can_move(LINE[0], target))
	assert_true(game.move(LINE[0], target))
	assert_eq(game.populations.keys(), [target], "the whole population left")
	var arrived: int = game.populations[target]
	assert_eq(arrived + game.travel_deaths.get(target, 0), 2000, "all went, less travel deaths")


func test_a_hex_nine_steps_away_is_out_of_reach() -> void:
	var game := _line_game()
	assert_true(MoveRange.reachable(game, LINE[0]).has(LINE[8]), "eight steps is in reach")
	assert_true(not MoveRange.reachable(game, LINE[0]).has(LINE[9]))
	assert_true(not game.can_move(LINE[0], LINE[9]))


func test_closed_land_blocks_the_way() -> void:
	var game := _line_game()
	game.region_map.regions[LINE[3]]["biome"] = CLOSED_BIOME
	assert_eq(MoveRange.reachable(game, LINE[0]), [LINE[1], LINE[2]] as Array[int])


func test_a_competitors_land_blocks_the_way() -> void:
	var game := _line_game()
	game.rivals[0]["populations"][LINE[3]] = 500
	assert_eq(MoveRange.reachable(game, LINE[0]), [LINE[1], LINE[2]] as Array[int])
	assert_true(not game.can_move(LINE[0], LINE[4]))


func test_a_full_hex_is_passed_through_but_not_ended_on() -> void:
	var game := _line_game()
	game.populations[LINE[2]] = game.cap(LINE[2])
	var reach := MoveRange.reachable(game, LINE[0])
	assert_true(not reach.has(LINE[2]), "no room in the full hex")
	assert_true(reach.has(LINE[3]), "the way goes on behind it")
	assert_true(not reach.has(LINE[0]), "the start is never a target")


func test_a_spread_still_reaches_only_a_neighbour() -> void:
	var game := _line_game()
	assert_true(game.can_spread(LINE[0], LINE[1]))
	assert_true(not game.can_spread(LINE[0], LINE[2]))
	assert_true(not game.spread(LINE[0], LINE[2]))
	assert_eq(game.populations, {LINE[0]: 2000})


## FightGame's species with 2,000 in LINE[0], every biome open, and the map relinked into
## LINE: each hex of it touches only the hexes before and after it. The others touch none.
static func _line_game() -> RefCounted:
	var game := FightGame.make(["fits"], ["fits"])
	for region: Dictionary in game.region_map.regions:
		region["neighbors"] = [] as Array[int]
	for index: int in LINE.size():
		var neighbors: Array[int] = []
		if index > 0:
			neighbors.append(LINE[index - 1])
		if index < LINE.size() - 1:
			neighbors.append(LINE[index + 1])
		game.region_map.regions[LINE[index]]["neighbors"] = neighbors
	return game
