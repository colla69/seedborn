## The map screen lights the hexes a move reaches beyond the neighbours, as a phone shows it.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MoveRange := preload("res://src/game/move_range.gd")


func test_a_hex_three_steps_away_is_lit_and_offers_only_move() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	game.rivals = [] as Array[Dictionary]
	var from: int = game.populations.keys()[0]
	var far := _three_steps_from(game, from)
	assert_true(far >= 0, "the map has a hex three steps away")
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(from)
	assert_true(board.lit.has(far), "the far hex is lit")
	board.region_tapped.emit(far)
	await Phone.lay_out()
	assert_true(screen.get_node("%SpreadChoice").visible)
	assert_true(screen.get_node("%SpreadChoice").disabled, "a spread reaches only a neighbour")
	assert_true(
		screen.get_node("%SpreadChoice").text.contains("reaches only next door"),
		"the disabled Spread says why, not the numbers of a spread that cannot happen"
	)
	assert_true(not screen.get_node("%MoveChoice").disabled, "a move reaches it")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()


func test_a_tap_on_a_held_hex_three_steps_away_selects_it() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	game.rivals = [] as Array[Dictionary]
	var from: int = game.populations.keys()[0]
	var far := _three_steps_from(game, from)
	assert_true(far >= 0, "the map has a hex three steps away")
	game.populations[far] = game.populations[from]
	assert_true(MoveRange.reachable(game, from).has(far), "a move reaches the held far hex")
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(from)
	board.region_tapped.emit(far)
	await Phone.lay_out()
	assert_eq(board.selected, far, "the tap selects the held far hex")
	assert_true(not screen.get_node("%ActionMenu").visible, "no menu opens")
	phone.free()


## The lowest id among the hexes three steps from region_id that a move can end on, or -1.
static func _three_steps_from(game: RefCounted, region_id: int) -> int:
	var seen: Array[int] = [region_id]
	var ring: Array[int] = [region_id]
	for _step: int in 3:
		var next: Array[int] = []
		for id: int in ring:
			for neighbor: int in game.region_map.regions[id]["neighbors"]:
				if not seen.has(neighbor):
					seen.append(neighbor)
					next.append(neighbor)
		ring = next
	ring.sort()
	for id: int in ring:
		if MoveRange.reachable(game, region_id).has(id):
			return id
	return -1
