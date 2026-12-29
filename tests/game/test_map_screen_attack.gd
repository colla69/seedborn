## On a rival's region the menu holds one Fight button. Fight is a spread into the region:
## it names the outcome, a losing fight looks like a warning and asks before it attacks.
## Empty land opens no menu.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const FightGame := preload("res://tests/game/fight_game.gd")
const GameState := preload("res://src/game/game_state.gd")
const FightRule := preload("res://src/game/fight_rule.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TideBox := preload("res://src/ui/tide_box.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION


func test_a_rivals_region_shows_only_fight() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var screen := _open_on(game, RIVAL_REGION)
	assert_true(screen.get_node("%ActionMenu").visible, "the menu shows")
	assert_true(screen.get_node("%FightChoice").visible, "Fight shows")
	assert_eq(screen.get_node("%ActionMenu/Choices").get_child_count(), 1, "only Fight")
	screen.free()


## Time runs while the menu is open, and each step shows the selection again: once the
## rival has left the hex, there is nothing to fight, so the menu closes.
func test_the_menu_closes_when_the_rival_leaves_the_hex() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var screen := _open_on(game, RIVAL_REGION)
	assert_true(screen.get_node("%ActionMenu").visible, "the menu shows")
	game.rivals[0]["populations"] = {}
	screen._show_selection()
	assert_true(not screen.get_node("%ActionMenu").visible, "the menu closes")
	assert_eq(screen.get("_target"), -1, "and Fight has no target")
	screen.free()


func test_an_empty_open_region_opens_no_menu() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var screen := _open_on(game, _empty_neighbor(game))
	assert_true(not screen.get_node("%ActionMenu").visible, "no menu, so no Fight")
	screen.free()


func test_a_winning_fight_says_so_and_attacks_at_once() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var expected := FightGame.make(["fits"], ["fits", "never"])
	assert_true(expected.spread(SPECIES_REGION, RIVAL_REGION), "the direct spread")
	var screen := _open_on(game, RIVAL_REGION)
	var fight: Button = screen.get_node("%FightChoice")
	assert_eq(fight.text, "Fight\n1,000 attack · you win\n%s" % _stats(game))
	assert_true(not fight.has_theme_stylebox_override("normal"), "no warning on a win")
	fight.pressed.emit()
	assert_true(not screen.get_node("%AttackConfirm").visible, "a win needs no question")
	assert_eq(game.populations, expected.populations)
	assert_eq(game.rivals[0]["populations"], expected.rivals[0]["populations"])
	assert_eq(game.evolution_points, expected.evolution_points)
	screen.free()


func test_a_losing_fight_names_the_dead_and_looks_like_a_warning() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var screen := _open_on(game, RIVAL_REGION)
	var fight: Button = screen.get_node("%FightChoice")
	assert_eq(fight.text, "Fight\n1,000 attack · all 1,000 die\n%s" % _stats(game))
	assert_true(fight.has_theme_stylebox_override("normal"), "a warning on a loss")
	screen.free()


func test_a_tie_is_a_loss() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	var screen := _open_on(game, RIVAL_REGION)
	var fight: Button = screen.get_node("%FightChoice")
	assert_eq(fight.text, "Fight\n1,000 attack · all 1,000 die\n%s" % _stats(game))
	assert_true(fight.has_theme_stylebox_override("normal"), "a warning on a tie")
	screen.free()


func test_a_losing_fight_asks_first_and_cancel_changes_nothing() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var screen := _open_on(game, RIVAL_REGION)
	var confirm: Control = screen.get_node("%AttackConfirm")
	screen.get_node("%FightChoice").pressed.emit()
	assert_true(confirm.visible, "a loss asks first")
	var style := (confirm.get_node("Center/Panel") as Control).get_theme_stylebox("panel")
	assert_eq((style as TideBox).fill, PlanetPalette.current()["glass"], "the question is glass")
	assert_eq(
		screen.get_node("%AttackQuestion").text,
		"Attack the Testlings? All 1,000 attackers will die."
	)
	assert_eq(game.populations, {SPECIES_REGION: 2000}, "no attack before the answer")
	screen.get_node("%CancelAttackButton").pressed.emit()
	assert_true(not confirm.visible, "cancel closes the question")
	assert_true(screen.get_node("%FightChoice").visible, "back on the same Fight")
	assert_eq(game.populations, {SPECIES_REGION: 2000})
	assert_eq(game.rivals[0]["populations"], {RIVAL_REGION: 1000})
	assert_eq(game.evolution_points, 10)
	screen.free()


func test_a_confirmed_losing_fight_does_what_spread_does() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var expected := FightGame.make(["fits", "never"], ["fits"])
	assert_true(expected.spread(SPECIES_REGION, RIVAL_REGION), "the direct spread")
	var screen := _open_on(game, RIVAL_REGION)
	screen.get_node("%FightChoice").pressed.emit()
	screen.get_node("%AttackButton").pressed.emit()
	assert_true(not screen.get_node("%AttackConfirm").visible, "the question closes")
	assert_eq(game.populations, expected.populations)
	assert_eq(game.rivals[0]["populations"], expected.rivals[0]["populations"])
	assert_eq(game.evolution_points, expected.evolution_points)
	screen.free()


func test_fight_is_disabled_and_says_why_with_too_few_here() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	game.populations[SPECIES_REGION] = GameState.SPREAD_MIN_POPULATION - 1
	var screen := _open_on(game, RIVAL_REGION)
	var fight: Button = screen.get_node("%FightChoice")
	assert_true(fight.disabled, "too few to fight")
	assert_eq(fight.text, "Fight\nneeds %d here" % GameState.SPREAD_MIN_POPULATION)
	screen.free()


func test_fight_is_open_without_points() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	game.evolution_points = 0
	var screen := _open_on(game, RIVAL_REGION)
	var fight: Button = screen.get_node("%FightChoice")
	assert_true(not fight.disabled, "0 EP can fight")
	assert_true(not fight.text.contains("EP"), fight.text)
	screen.free()


## Such as "STR 0 vs TGH 160 · … · rest 480 vs 160", the stats of the species' attack on
## the rival's region; tests/game/test_fight_rule.gd checks the text itself.
func _stats(game: RefCounted) -> String:
	return FightRule.species_attack_text(game, RIVAL_REGION)


## A neighbor of the species' region that no one holds.
func _empty_neighbor(game: RefCounted) -> int:
	var neighbors: Array = game.region_map.regions[SPECIES_REGION]["neighbors"]
	return neighbors.filter(func(id: int) -> bool: return id != RIVAL_REGION)[0]


func _open_on(game: RefCounted, target: int) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(SPECIES_REGION)
	board.region_tapped.emit(target)
	return screen
