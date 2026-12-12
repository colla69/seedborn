## The map screen tells right away how a fight for a region ended, in a plain line under
## the story, and flashes the hex of the fight: after the species' attack and after a turn
## in which a rival attacked. The next action clears the line. The hex keeps the fight's
## mark until the next skip starts, and a tap on it tells the fight.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const FightGame := preload("res://tests/game/fight_game.gd")
const GameState := preload("res://src/game/game_state.gd")
const FightRule := preload("res://src/game/fight_rule.gd")
const MapClock := preload("res://tests/game/map_clock.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION
## Turns a rival gets to attack the species' region: it spreads on about half of them.
const ATTACK_TURNS := 40
## The last region of the 6-wide map's first row, three hexes from the rival.
const FAR_REGION := 5


func test_a_lost_attack_names_the_region_the_rival_and_the_dead() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var stats := FightRule.species_attack_text(game, RIVAL_REGION)
	var screen := _open_on_the_rival(game)
	screen.get_node("%FightChoice").pressed.emit()
	screen.get_node("%AttackButton").pressed.emit()
	var news: Label = screen.get_node("%FightNews")
	assert_true(news.visible, "the line shows")
	assert_eq(
		news.text,
		(
			"Lost the fight for %s to the Testlings: 1,000 died\n%s"
			% [_name(game, RIVAL_REGION), stats]
		)
	)
	_assert_flashed(screen, [RIVAL_REGION])
	screen.free()


func test_a_won_attack_names_the_region_the_rival_and_those_that_moved_in() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var stats := FightRule.species_attack_text(game, RIVAL_REGION)
	var screen := _open_on_the_rival(game)
	screen.get_node("%FightChoice").pressed.emit()
	var news: Label = screen.get_node("%FightNews")
	assert_true(news.visible, "the line shows")
	assert_eq(
		news.text,
		"Won %s from the Testlings: 1,000 moved in\n%s" % [_name(game, RIVAL_REGION), stats]
	)
	_assert_flashed(screen, [RIVAL_REGION])
	screen.free()


func test_the_next_action_clears_the_line_but_the_mark_stays_until_the_next_skip() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var screen := _open_on_the_rival(game)
	screen.get_node("%FightChoice").pressed.emit()
	screen.get_node("%AttackButton").pressed.emit()
	var board: Control = screen.get_node("%Board")
	board.get("_fight_tween").custom_step(HexBoard.FIGHT_HOLD_SECONDS + HexBoard.FIGHT_FADE_SECONDS)
	assert_eq(board.fight_glow, 0.0, "the outline faded")
	assert_eq(board.fought, [RIVAL_REGION] as Array[int], "the mark stays after the fade")
	_move_off(screen, game)
	assert_true(not screen.get_node("%FightNews").visible, "the line is gone")
	assert_eq(board.fought, [RIVAL_REGION] as Array[int], "the mark stays after an action")
	var fights_before: int = game.contact.fights.size()
	screen.pass_time(MapClock.step_seconds(screen) * MapClock.SLACK)
	assert_eq(game.last_steps.size(), 1, "the next skip's first inner step ran")
	var new_regions: Array[int] = []
	for fight: Dictionary in game.contact.fights.slice(fights_before):
		new_regions.append(fight["region"])
	assert_eq(board.fought, new_regions, "only that step's fights are marked")
	if not new_regions.has(RIVAL_REGION):
		board.region_tapped.emit(RIVAL_REGION)
		var info: String = screen.get("_info").text
		assert_true(not info.begins_with("Lost the fight"), "a tap tells no old fight: %s" % info)
	screen.free()


func test_tapping_a_marked_hex_tells_its_fight_in_the_info_box() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var stats := FightRule.species_attack_text(game, RIVAL_REGION)
	var screen := _open_on_the_rival(game)
	screen.get_node("%FightChoice").pressed.emit()
	screen.get_node("%AttackButton").pressed.emit()
	_move_off(screen, game)
	screen.get_node("%Board").region_tapped.emit(RIVAL_REGION)
	var info: String = screen.get("_info").text
	var line := (
		"Lost the fight for %s to the Testlings: 1,000 died\n%s"
		% [_name(game, RIVAL_REGION), stats]
	)
	assert_true(info.begins_with(line), "the info box starts with the fight: %s" % info)
	screen.free()


## Moves the species from its region to a free neighbor, an action without a fight, and
## leaves nothing selected.
func _move_off(screen: Control, game: RefCounted) -> void:
	var board: Control = screen.get_node("%Board")
	var neighbors: Array = game.region_map.regions[SPECIES_REGION]["neighbors"]
	var free_neighbor: int = neighbors.filter(func(id: int) -> bool: return id != RIVAL_REGION)[0]
	board.region_tapped.emit(SPECIES_REGION)
	board.region_tapped.emit(free_neighbor)
	screen.get_node("%MoveChoice").pressed.emit()
	assert_true(game.populations.has(free_neighbor), "the move happened")


func test_a_rival_that_took_a_region_is_named_with_the_dead_after_the_turn() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	game.rivals[0]["populations"][RIVAL_REGION] = 6000
	# Far from the rival, so the game goes on, and the map stays, when the rival takes 0.
	game.populations[FAR_REGION] = 4000
	var stats := FightRule.rival_attack_text(game, 0, SPECIES_REGION)
	var screen := _open(game)
	var news: Label = screen.get_node("%FightNews")
	var told := false
	for _turn: int in ATTACK_TURNS:
		MapClock.run_skip(screen)
		if not game.populations.has(SPECIES_REGION):
			var dead: int = game.last_deaths[SPECIES_REGION][GameState.DEATH_RIVALS]
			assert_true(dead > 0, "the species died there")
			assert_eq(
				news.text,
				(
					"The Testlings took %s: %s died\n%s"
					% [_name(game, SPECIES_REGION), GameState.grouped(dead), stats]
				)
			)
			_assert_flashed(screen, [SPECIES_REGION])
			told = true
			break
		assert_true(not news.visible, "no line on a turn without a fight")
	assert_true(told, "the rival took the species' region")
	screen.free()


func test_a_rival_attack_the_species_held_says_the_rival_lost() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	game.rivals[0]["populations"][RIVAL_REGION] = 6000
	var stats := FightRule.rival_attack_text(game, 0, SPECIES_REGION)
	var screen := _open(game)
	var news: Label = screen.get_node("%FightNews")
	var told := false
	for _turn: int in ATTACK_TURNS:
		var fights_before: int = game.contact.fights.size()
		MapClock.run_skip(screen)
		if game.contact.fights.size() > fights_before:
			assert_true(game.populations.has(SPECIES_REGION), "the species held")
			assert_eq(
				news.text,
				"The Testlings attacked %s and lost\n%s" % [_name(game, SPECIES_REGION), stats]
			)
			_assert_flashed(screen, [SPECIES_REGION])
			told = true
			break
	assert_true(told, "the rival attacked")
	screen.free()


func _assert_flashed(screen: Control, regions: Array[int]) -> void:
	var board: Control = screen.get_node("%Board")
	assert_eq(board.fought, regions)
	assert_eq(board.fight_glow, 1.0)


func _name(game: RefCounted, region_id: int) -> String:
	return game.biome_name(game.region_map.regions[region_id]["biome"])


func _open(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func _open_on_the_rival(game: RefCounted) -> Control:
	var screen := _open(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(SPECIES_REGION)
	board.region_tapped.emit(RIVAL_REGION)
	return screen
