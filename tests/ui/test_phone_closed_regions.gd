## Closed regions and their openers on the map screen, on a phone. It sits apart from
## test_phone_screens.gd, which is at gdlint's length limit.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const RegionInfo := preload("res://src/game/region_info.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")

const SEEDS := 6


## A new game shows every region of another biome than the first as closed; a tap on a
## closed neighbor names the traits that open it in Info, and the screen still fits.
func test_the_map_screen_shows_closed_regions_and_their_openers_on_a_phone() -> void:
	# Seeds whose home touches only other biomes, so every neighbour is closed.
	for seed_value: int in BoxedIn.seeds(SEEDS):
		var game := GameState.new_game(seed_value, true)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		var label := "seed %d" % seed_value
		var start: int = game.start_region
		var home: String = game.region_map.regions[start]["biome"]
		var foreign: Array = game.region_map.regions.filter(
			func(region: Dictionary) -> bool: return region["biome"] != home
		)
		assert_eq(board.closed.size(), foreign.size(), label)
		assert_true(not board.closed.has(start), "%s: the first region is open" % label)
		var neighbor: int = game.region_map.regions[start]["neighbors"][0]
		var openers := RegionInfo.three_openers(game, game.region_map.regions[neighbor]["biome"])
		var told := RegionInfo.CLOSED_TEXT % ", ".join(openers)
		if openers.is_empty():
			told = RegionInfo.UNREACHABLE
		board.region_tapped.emit(start)
		board.region_tapped.emit(neighbor)
		await Phone.lay_out()
		var info: String = screen.get_node("%Info").text
		assert_true(info.contains(told), "%s: %s" % [label, info])
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		phone.free()
