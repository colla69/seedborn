## Getting to a land and living there on the three trees: which abilities get the species
## to each land of "Getting there and living there" in research/concept.md, which let it
## live there, wings over water, the harsh land, and what the instinct settles.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const TreeGrowth := preload("res://src/evolution/tree_growth.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const MoveRange := preload("res://src/game/move_range.gd")
const Instinct := preload("res://src/game/instinct.gd")
const Osmosis := preload("res://src/game/osmosis.gd")
const Flight := preload("res://src/game/flight.gd")
const BoardMarks := preload("res://src/game/board_marks.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const LegendPanel := preload("res://src/game/legend_panel.gd")

const SEED := 42
const HOME := "test_home"
const ICE := "ice_sheet"
const PLAINS := "plains"
const SEA := "open_sea"
const RICH := 10000
## A line of hexes the tests relink the map into; LINE[0] is the start region.
const LINE_SIZE := 8


## A growth whose held traits give just the abilities the test names.
class GivenGrowth:
	extends "res://src/evolution/tree_growth.gd"

	var given: Array[String] = []

	func _init(paths: Dictionary, dials: Dictionary, abilities_given: Array[String]) -> void:
		super(paths, dials)
		given = abilities_given

	func abilities(_biome: String) -> Array[String]:
		return given


func test_each_land_is_reached_only_by_its_abilities_and_lived_in_by_its_own() -> void:
	for land: Dictionary in ThreeTrees.lands():
		var biome: String = land["biome"]
		var game := _line_game()
		var region := _line(game, 1)
		game.region_map.regions[region]["biome"] = biome
		var way: String = land["reach"][0]
		_give(game, [way] as Array[String])
		assert_true(game.is_open(region), "%s gets to %s" % [way, biome])
		_give(game, [_ability_not_in(land["reach"])] as Array[String])
		assert_true(not game.is_open(region), "%s stays closed without a way in" % biome)
		var live: Array = land["live"]
		_give(game, [way] as Array[String])
		assert_eq(game.lives_in(region), live.is_empty(), "%s with no live ability" % biome)
		if not live.is_empty():
			_give(game, [way, live[0]] as Array[String])
			assert_true(game.lives_in(region), "%s lets them live in %s" % [live[0], biome])


func test_the_home_biome_is_open_and_livable_with_no_ability() -> void:
	var game := _line_game()
	game.region_map.regions[game.start_region]["biome"] = ICE
	_give(game, [] as Array[String])
	assert_true(game.is_open(game.start_region))
	assert_true(game.lives_in(game.start_region))


func test_glide_crosses_one_hex_of_water() -> void:
	var game := _sea_game(1, ["glide"] as Array[String])
	assert_eq(MoveRange.crossings(game, _line(game, 0)), [_line(game, 2)] as Array[int])
	game = _sea_game(2, ["glide"] as Array[String])
	assert_eq(MoveRange.crossings(game, _line(game, 0)), [] as Array[int])


func test_fly_few_crosses_three_hexes_of_water() -> void:
	var game := _sea_game(3, ["fly_few", "glide"] as Array[String])
	var beyond := _line(game, 4)
	assert_eq(MoveRange.crossings(game, _line(game, 0)), [beyond] as Array[int], "best counts")
	assert_true(game.can_move(_line(game, 0), beyond), "a move crosses")
	assert_true(game.can_spread(_line(game, 0), beyond), "a spread crosses")
	assert_true(not MoveRange.reachable(game, _line(game, 0)).has(_line(game, 1)), "no stop at sea")
	game = _sea_game(4, ["fly_few"] as Array[String])
	assert_eq(MoveRange.crossings(game, _line(game, 0)), [] as Array[int])


func test_fly_far_crosses_any_water() -> void:
	var game := _sea_game(6, ["fly_far"] as Array[String])
	var beyond := _line(game, 7)
	assert_eq(MoveRange.crossings(game, _line(game, 0)), [beyond] as Array[int])
	assert_true(game.move(_line(game, 0), beyond))
	assert_true(game.populations.has(beyond), "they landed beyond the sea")


## Each body of water is walked once per change, not once for every coast hex a move's
## frontier holds, so fly_far on a big ocean does not stall a turn.
func test_fly_far_walks_each_sea_once_and_shares_its_shore() -> void:
	var game := _sea_game(6, ["fly_far"] as Array[String])
	var start := _line(game, 0)
	var beyond := _line(game, 7)
	MoveRange.crossings(game, start)
	var shore: Array = game.three.shores[_line(game, 1)]
	assert_eq(shore, [start, beyond] as Array[int], "both coasts of the sea")
	for index: int in range(1, 7):
		assert_true(is_same(game.three.shores[_line(game, index)], shore), "one list per sea")
	assert_eq(MoveRange.crossings(game, beyond), [start] as Array[int], "back over the same sea")


func test_no_wings_cross_no_water() -> void:
	var game := _sea_game(1, ["walk"] as Array[String])
	assert_eq(MoveRange.crossings(game, _line(game, 0)), [] as Array[int])
	assert_true(not game.can_spread(_line(game, 0), _line(game, 2)))


func test_an_ice_sheet_group_shrinks_takes_woolly_coat_and_grows_again() -> void:
	var game := _line_game()
	var ice := _line(game, 1)
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	_grow_a_step(game, "body")
	game.set_mood(Instinct.HOLD)
	game.populations[ice] = 1000
	game.end_turn()
	var deaths: Dictionary = game.last_deaths.get(ice, {})
	assert_true(deaths.get(GameState.DEATH_LAND, 0) > 0, "the land kills: %s" % deaths)
	assert_true(game.populations.get(ice, 0) < 1000, "the group shrank")
	var offered: Array[String] = []
	for offer: Dictionary in game.three.groups.offers(ICE):
		offered.append(offer["trait"])
	assert_true(offered.has("woolly_coat"), "Cold offers Woolly Coat: %s" % [offered])
	game.evolution_points = RICH
	var why_not: String = game.can_unlock("woolly_coat", ICE)
	assert_true(game.unlock("woolly_coat", ICE), "took Woolly Coat: %s" % why_not)
	assert_true(game.lives_in(ice), "they can live there now")
	var before: int = game.populations[ice]
	for _turn: int in 3:
		game.end_turn()
	assert_eq(game.last_deaths.get(ice, {}).get(GameState.DEATH_LAND, 0), 0, "no more toll")
	assert_true(game.populations.get(ice, 0) > before, "the group grows again")


func test_harsh_land_takes_three_percent_a_step_and_lets_nobody_be_born() -> void:
	var game := _line_game()
	var ice := _line(game, 1)
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	var change := {"births": 50, "deaths": {GameState.DEATH_AGE: 40}, "next": 1010}
	game.three.harsh_land(game, ice, 1000, change)
	assert_eq(ThreeTreeGame.UNLIVABLE_DEATH_PERCENT, 3)
	assert_eq(change["births"], 0)
	assert_eq(change["deaths"][GameState.DEATH_LAND], 30)
	assert_eq(change["deaths"][GameState.DEATH_AGE], 0, "no renewal, so no deaths of age")
	assert_eq(change["next"], 970)


func test_the_instinct_never_settles_harsh_land_but_a_move_goes_there() -> void:
	var game := _line_game()
	var home := _line(game, 0)
	var ice := _line(game, 1)
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	game.populations = {home: game.cap(home)}
	game.turn = Osmosis.CLAIM_SKIPS * 2
	for mood: String in [Instinct.SETTLE, Instinct.EXPAND]:
		game.set_mood(mood)
		Instinct.act(game)
		assert_true(not game.populations.has(ice), "%s keeps out of the ice" % mood)
	assert_true(game.move(home, ice), "the player's move goes there")
	assert_true(game.populations.has(ice))


func test_the_heading_may_be_settled_even_if_harsh() -> void:
	var game := _line_game()
	var ice := _line(game, 1)
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	assert_true(not game.may_settle(ice))
	game.set_heading(ice)
	assert_true(game.may_settle(ice))


func test_fleeing_prefers_land_they_can_live_in() -> void:
	var game := _line_game()
	var plains := _line(game, 0)
	var home := _line(game, 1)
	var ice := _line(game, 2)
	game.region_map.regions[plains]["biome"] = PLAINS
	game.start_region = home
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	game.events.clear()
	var sizes := {home: 1000}
	var event := {"regions": [], "end_turn": game.turn}
	assert_true(game.fit(ice) >= game.fit(plains), "the ice fits no worse, so only living counts")
	assert_eq(Flight.refuge_from(game, sizes, home, event), plains, "plains before ice")
	game.region_map.regions[plains]["biome"] = ICE
	game.three._changed()
	var refuge := Flight.refuge_from(game, sizes, home, event)
	assert_true(refuge != GameState.NO_REGION, "else any other land")


func test_shedding_a_way_in_closes_the_land_but_keeps_the_group() -> void:
	var game := _line_game()
	var plains := _line(game, 1)
	game.region_map.regions[plains]["biome"] = PLAINS
	_give(game, ["walk"] as Array[String])
	game.populations[plains] = 1000
	_give(game, [] as Array[String])
	assert_true(not game.is_open(plains), "nobody new gets there")
	game.set_mood(Instinct.HOLD)
	game.end_turn()
	assert_true(game.populations.has(plains), "the group stays")


func test_the_map_marks_land_they_can_get_to_but_not_live_in() -> void:
	var game := _line_game()
	var ice := _line(game, 1)
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	assert_true(BoardMarks.harsh_regions(game).has(ice))
	assert_true(not BoardMarks.harsh_regions(game).has(_line(game, 0)), "home is livable")
	var ids: Array[String] = []
	for mark: Dictionary in HexBoard.MARKS:
		ids.append(mark["id"])
	assert_true(ids.has("Harsh"), "the Map guide has the row")
	assert_eq(BoardMarks.harsh_regions(GameState.new_game(SEED, true)), [] as Array[int])


func test_the_map_guide_shows_the_harsh_row_only_on_the_three_trees() -> void:
	var panel: Control = LegendPanel.new()
	var row: Control = panel.find_child("Mark_Harsh", true, false)
	assert_true(not row.visible, "hidden with the switch off")
	panel.show_three_trees(true)
	assert_true(row.visible, "shown with the switch on")
	panel.free()


func test_a_spread_brings_the_answers_that_let_them_live_there_at_once() -> void:
	var game := _line_game()
	var home := _line(game, 0)
	var ice := _line(game, 1)
	game.region_map.regions[ice]["biome"] = ICE
	_give(game, ["walk"] as Array[String])
	_grow_a_step(game, "body")
	game.three.groups.give(HOME, "woolly_coat")
	assert_true(not game.lives_in(ice), "nobody holds the ice yet")
	assert_true(game.spread(home, ice))
	assert_true(game.lives_in(ice), "the new group brought Woolly Coat")


# Old tree: goes with its code
func test_without_the_three_trees_lives_in_is_is_open() -> void:
	var game := GameState.new_game(SEED, true, false)
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		assert_eq(game.lives_in(id), game.is_open(id))
		assert_eq(game.may_settle(id), game.is_open(id))
	assert_eq(MoveRange.crossings(game, game.start_region), [] as Array[int])


## A three-trees game whose map is relinked into a line of LINE_SIZE hexes from the start
## region, all of the home biome HOME, with no rival on it and 2,000 at the start.
func _line_game() -> RefCounted:
	var game := GameState.new_game(SEED, true, true)
	for rival: Dictionary in game.rivals:
		rival["populations"].clear()
	for region: Dictionary in game.region_map.regions:
		region["neighbors"] = [] as Array[int]
	for index: int in LINE_SIZE:
		var id := _line(game, index)
		var neighbors: Array[int] = []
		if index > 0:
			neighbors.append(_line(game, index - 1))
		if index < LINE_SIZE - 1:
			neighbors.append(_line(game, index + 1))
		game.region_map.regions[id]["neighbors"] = neighbors
		game.region_map.regions[id]["biome"] = HOME
	game.populations = {game.start_region: 2000}
	game.three.sync_groups(game)
	return game


## A line game with water_hexes hexes of sea after the start, land behind them, and
## a growth that gives abilities.
func _sea_game(water_hexes: int, abilities: Array[String]) -> RefCounted:
	var game := _line_game()
	for index: int in range(1, water_hexes + 1):
		game.region_map.regions[_line(game, index)]["biome"] = SEA
	_give(game, abilities)
	return game


## The index-th hex of the line: the start region and the ids after it, wrapping round.
func _line(game: RefCounted, index: int) -> int:
	return (game.start_region + index) % game.region_map.regions.size()


func _give(game: RefCounted, abilities: Array[String]) -> void:
	var real: TreeGrowth = game.three.growth
	game.three.growth = GivenGrowth.new(real._paths, real._dials, abilities)
	game.three._changed()


## Takes the first open step of the tree, so the group's answers on it have a free step.
func _grow_a_step(game: RefCounted, tree_id: String) -> void:
	for choice: Dictionary in game.three.growth.choices(tree_id):
		if choice["open"]:
			game.three.growth.take(choice["id"], 0)
			break
	game.three.groups.set_places(game.three.places())
	game.three._changed()


func _ability_not_in(ways: Array) -> String:
	for ability: String in ["walk", "climb", "swim", "glide", "fly_few", "fly_far"]:
		if not ways.has(ability):
			return ability
	return ""
