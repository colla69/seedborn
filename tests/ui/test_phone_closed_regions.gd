## Closed regions and their openers on the map screen, on a phone. It sits apart from
## test_phone_screens.gd, which is at gdlint's length limit.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const RegionInfo := preload("res://src/game/region_info.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")
const MapScreen := preload("res://src/game/map_screen.gd")
const ReachFacts := preload("res://src/story/reach_facts.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")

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
		var openers: Array[String] = game.openers_of(neighbor)
		var told := RegionInfo.CLOSED_TEXT % ", ".join(openers.slice(0, PartGrowth.MOST_NAMED))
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


## A closed neighbour whose biome no step reaches has no opener: the menu says there is
## no way there yet, and the story does not call the region wanted.
func test_a_closed_region_that_no_step_reaches_has_no_way_there() -> void:
	var game := GameState.new_game(BoxedIn.seeds(1)[0], true)
	var neighbor: int = game.region_map.regions[game.start_region]["neighbors"][0]
	game.region_map.regions[neighbor]["biome"] = "test_nowhere"
	assert_true(not game.is_open(neighbor), "closed")
	assert_eq(game.openers_of(neighbor), [] as Array[String])
	assert_true(not ReachFacts.holds("region_wanted", game, neighbor, true), "not wanted")
	var screen: Control = MapScreenScene.instantiate()
	screen._game = game
	screen._target = neighbor
	assert_eq(screen._closed_detail(), MapScreen.CLOSED_NO_WAY)
	screen.free()
