## Rivals that live differently share the land, and the map shows it: a shared region
## draws both circles, the Info line names neighbours or competitors with both niches, and
## the menu spreads into a neighbour's region but fights for a competitor's.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const LegendPanel := preload("res://src/game/legend_panel.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const GameState := preload("res://src/game/game_state.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const Neighbours := preload("res://tests/game/test_game_state_neighbours.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION


func test_a_shared_region_draws_both_circles_apart_in_its_hex() -> void:
	var game := _neighbour_game()
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION), "the species moves in beside them")
	var screen := _open_on(game, RIVAL_REGION)
	await DragInput.lay_out()
	var board: Control = screen.get_node("%Board")
	assert_true(board.is_shared(RIVAL_REGION), "shared")
	var hex: Rect2 = board.hex_rect(RIVAL_REGION)
	var species_at: Vector2 = board.population_center(RIVAL_REGION)
	var rival_at: Vector2 = board.rival_center(RIVAL_REGION)
	assert_true(hex.has_point(species_at), "the species' circle is in its hex")
	assert_true(hex.has_point(rival_at), "the rival's circle is in its hex")
	# Even a full circle neither covers the other's number nor leaves the hex's sides.
	var biggest := hex.size.y / 2.0 * HexBoard.MAX_CIRCLE * HexBoard.SHARED_SCALE
	assert_true(species_at.distance_to(rival_at) > biggest, "%s %s" % [species_at, rival_at])
	assert_true(species_at.x - biggest > hex.position.x, "the species' circle leaves the hex")
	assert_true(rival_at.x + biggest < hex.end.x, "the rival's circle leaves the hex")
	screen.free()


func test_a_region_only_a_rival_holds_draws_its_circle_in_the_middle() -> void:
	var screen := _open_on(_neighbour_game(), RIVAL_REGION)
	var board: Control = screen.get_node("%Board")
	assert_true(not board.is_shared(RIVAL_REGION), "not shared")
	assert_eq(board.rival_center(RIVAL_REGION), board.center_of(RIVAL_REGION))
	assert_eq(board.population_center(SPECIES_REGION), board.center_of(SPECIES_REGION))
	screen.free()


func test_the_map_guide_explains_a_shared_region() -> void:
	var panel: Control = LegendPanel.new()
	var row := panel.find_child("Mark_Shared", true, false)
	assert_true(row != null, "a Shared row")
	if row != null:
		assert_eq((row.find_child("Title", true, false) as Label).text, "Shared")
		assert_eq(
			(row.find_child("Line", true, false) as Label).text,
			"You and a neighbour live here. Each has less room to grow."
		)
		assert_eq(row.get_child(0).side_circle, HexBoard.RIVAL_COLORS[0])
	panel.free()


func test_the_info_on_a_neighbours_region_says_neighbours_with_both_niches() -> void:
	var game := _neighbour_game()
	var screen := _open_on(game, RIVAL_REGION)
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("The Testlings live differently: neighbours"), info)
	assert_true(info.contains(_niches(game)), info)
	screen.free()


func test_the_info_on_a_rivals_region_gives_its_lifespan() -> void:
	var game := _neighbour_game()
	var screen := _open_on(game, RIVAL_REGION)
	var info: String = screen.get_node("%Info").text
	var years := GameState.grouped(Lifespan.rounded(Lifespan.of_rival(game, 0)))
	assert_true(info.contains("%s. They live about %s years" % [_niches(game), years]), info)
	screen.free()


func test_the_info_on_a_competitors_region_says_competitors_with_both_niches() -> void:
	var game := _competitor_game()
	var screen := _open_on(game, RIVAL_REGION)
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("The Testlings live as you do: competitors"), info)
	assert_true(info.contains(_niches(game)), info)
	screen.free()


## A neighbour does not compete, so its region is free to head for.
func test_the_menu_heads_for_a_neighbours_region() -> void:
	var screen := _open_on(_neighbour_game(), RIVAL_REGION)
	var head: Button = screen.get_node("%HeadChoice")
	assert_true(head.visible, "Head here")
	assert_true(not screen.get_node("%FightChoice").visible, "no Fight")
	screen.free()


func test_the_menu_fights_for_a_competitors_region() -> void:
	var screen := _open_on(_competitor_game(), RIVAL_REGION)
	var fight: Button = screen.get_node("%FightChoice")
	assert_true(fight.visible and not fight.disabled, "Fight")
	assert_true(fight.text.begins_with("Fight"), fight.text)
	assert_true(not screen.get_node("%HeadChoice").visible, "no Head here")
	screen.free()


## A heading on a hex a competitor holds can still be stopped, beside the Fight, so it never
## pulls for good.
func test_a_heading_a_competitor_holds_can_still_be_stopped() -> void:
	var game := _competitor_game()
	game.set_heading(RIVAL_REGION)
	var screen := _open_on(game, RIVAL_REGION)
	var head: Button = screen.get_node("%HeadChoice")
	assert_true(screen.get_node("%FightChoice").visible, "Fight")
	assert_true(head.visible, "and a way to stop")
	assert_eq(head.text, "Stop heading")
	head.pressed.emit()
	assert_eq(game.heading, GameState.NO_REGION)
	screen.free()


## The species' niche, then the rival's, as short names: "… vs …".
func _niches(game: RefCounted) -> String:
	var species := Niche.of(TraitStats.of(game.species_traits()))
	var theirs := Niche.of(TraitStats.of(game.rival_traits(0)))
	return "%s vs %s" % [Niche.short_text(species), Niche.short_text(theirs)]


func _neighbour_game() -> RefCounted:
	return Neighbours._game(["fits"], ["fits", Neighbours.APART])


func _competitor_game() -> RefCounted:
	return Neighbours._game(["fits"], ["fits"])


func _open_on(game: RefCounted, target: int) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(SPECIES_REGION)
	board.region_tapped.emit(target)
	return screen
