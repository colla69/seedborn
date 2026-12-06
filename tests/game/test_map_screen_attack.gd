## A spread into a rival's region is an attack: the menu says so and names the outcome, a
## losing attack looks like a warning and asks before it attacks.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const FightGame := preload("res://tests/game/fight_game.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION


func test_a_winning_attack_says_so_and_attacks_at_once() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var screen := _open_on_the_rival(game)
	var spread: Button = screen.get_node("%SpreadChoice")
	assert_eq(spread.text, "Attack · 3 EP\n10 attack · fit %s · you win" % _fits(game))
	assert_true(not spread.has_theme_stylebox_override("normal"), "no warning on a win")
	spread.pressed.emit()
	assert_true(not screen.get_node("%AttackConfirm").visible, "a win needs no question")
	assert_eq(game.populations, {SPECIES_REGION: 10, RIVAL_REGION: 10})
	assert_true(not game.rivals[0]["populations"].has(RIVAL_REGION), "the rival lost it")
	screen.free()


func test_a_losing_attack_names_the_dead_and_looks_like_a_warning() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var screen := _open_on_the_rival(game)
	var spread: Button = screen.get_node("%SpreadChoice")
	assert_eq(spread.text, "Attack · 3 EP\n10 attack · fit %s · all 10 die" % _fits(game))
	assert_true(spread.has_theme_stylebox_override("normal"), "a warning on a loss")
	screen.free()


func test_a_tie_is_a_loss() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	var screen := _open_on_the_rival(game)
	var spread: Button = screen.get_node("%SpreadChoice")
	assert_eq(spread.text, "Attack · 3 EP\n10 attack · fit %s · all 10 die" % _fits(game))
	assert_true(spread.has_theme_stylebox_override("normal"), "a warning on a tie")
	screen.free()


func test_a_losing_attack_asks_first_and_cancel_changes_nothing() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var screen := _open_on_the_rival(game)
	var confirm: Control = screen.get_node("%AttackConfirm")
	screen.get_node("%SpreadChoice").pressed.emit()
	assert_true(confirm.visible, "a loss asks first")
	assert_eq(
		screen.get_node("%AttackQuestion").text,
		"Attack the Testlings? All 10 attackers will die."
	)
	assert_eq(game.populations, {SPECIES_REGION: 20}, "no attack before the answer")
	screen.get_node("%CancelAttackButton").pressed.emit()
	assert_true(not confirm.visible, "cancel closes the question")
	assert_eq(game.populations, {SPECIES_REGION: 20})
	assert_eq(game.rivals[0]["populations"], {RIVAL_REGION: 10})
	assert_eq(game.evolution_points, 10)
	screen.free()


func test_a_confirmed_losing_attack_does_what_spread_does() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var expected := FightGame.make(["fits", "never"], ["fits"])
	assert_true(expected.spread(SPECIES_REGION, RIVAL_REGION), "the direct spread")
	var screen := _open_on_the_rival(game)
	screen.get_node("%SpreadChoice").pressed.emit()
	screen.get_node("%AttackButton").pressed.emit()
	assert_true(not screen.get_node("%AttackConfirm").visible, "the question closes")
	assert_eq(game.populations, expected.populations)
	assert_eq(game.rivals[0]["populations"], expected.rivals[0]["populations"])
	assert_eq(game.evolution_points, expected.evolution_points)
	screen.free()


## Such as "61% vs 40%": the species' fit and the rival's in the rival's region.
func _fits(game: RefCounted) -> String:
	return "%d%% vs %d%%" % [game.fit(RIVAL_REGION), game.rival_fit(0, RIVAL_REGION)]


func _open_on_the_rival(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(SPECIES_REGION)
	board.region_tapped.emit(RIVAL_REGION)
	return screen
