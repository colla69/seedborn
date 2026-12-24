extends "res://tests/test_case.gd"

const Screenshot := preload("res://tools/screenshot.gd")
const Phone := preload("res://tests/ui/phone.gd")
const MainScene := preload("res://src/main.tscn")
const MapScene := preload("res://src/game/map_screen.tscn")
const FightGame := preload("res://tests/game/fight_game.gd")
const GameState := preload("res://src/game/game_state.gd")


## Back swaps the debug screen for the map and frees it, so the next step must find its
## button on the map, not on the freed screen.
func test_a_step_after_a_screen_swap_runs_on_the_new_screen() -> void:
	var phone := Phone.open(MainScene, func(screen: Control) -> void: screen.start_with(42, true))
	await Phone.lay_out()
	var problem: String = await Screenshot.run_steps(phone, ["press=BackButton", "wait=0"])
	assert_eq(problem, "")
	assert_true(Phone.screen_of(phone).find_child("LegendButton", true, false) != null)
	phone.free()


## tap=0 then tap=1 selects the species and opens the menu on the rival, as a player's taps.
func test_two_taps_open_the_menu_on_the_rival() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var phone := Phone.open(MapScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var problem: String = await Screenshot.run_steps(phone, ["tap=0", "tap=1"])
	assert_eq(problem, "")
	var fight := Phone.screen_of(phone).find_child("FightChoice", true, false) as Button
	assert_true(fight.is_visible_in_tree())
	assert_true(fight.text.begins_with("Fight"))
	phone.free()


## The creature screen is the Debug page of the creature steps, and press= picks a plan.
func test_the_creature_screen_shows_the_creature_steps() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(
		load(Screenshot.SCENES["creature"]) as PackedScene,
		func(screen: Control) -> void: screen.start_with(game)
	)
	await Phone.lay_out()
	var page := Phone.screen_of(phone).find_child("CreatureSteps", false, false)
	assert_true(page != null, "the page")
	var problem: String = await Screenshot.run_steps(phone, ["press=StarButton"])
	assert_eq(problem, "")
	var star := page.find_child("StarButton", true, false) as Button
	assert_true(star.button_pressed, "the star plan is chosen")
	assert_eq(Phone.problems(phone), [])
	phone.free()
