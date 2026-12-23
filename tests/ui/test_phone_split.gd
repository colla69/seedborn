## The map screen with a split waiting, as a phone shows it. Beside test_phone_screens.gd,
## which is at the line limit lint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const ScriptedPlay := preload("res://tools/scripted_play.gd")


## The split's card, with the two longest trait names of the tree on its buttons: card and
## buttons on the phone's screen, nothing cut off, and the clock held. The generated trees
## have no reshape step yet, so the test sets the split that waits.
func test_the_map_screen_with_a_split_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in 3:
		ScriptedPlay.play_turn(game)
	var traits: Array = game.tree.slice(1)
	traits.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool: return a["name"].length() > b["name"].length()
	)
	var region: int = game.populations.keys()[0]
	game.split.pending = {
		"trait": traits[0]["id"],
		"old": traits[1]["id"],
		"before": game.unlocked.duplicate(),
		"old_regions": [region],
		"new_regions": [region],
	}
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	assert_true(screen.get_node("%ChoiceCard").visible, "the card shows")
	assert_true(not screen.clock_runs(), "the clock is held")
	assert_eq((screen.get_node("%ChoiceTitle") as Label).text, game.split.CARD_TITLE)
	assert_eq((screen.get_node("%FleeButton") as Button).text, "Follow the %s" % traits[0]["name"])
	assert_eq((screen.get_node("%StayButton") as Button).text, "Follow the %s" % traits[1]["name"])
	var phone_rect := Rect2(Vector2.ZERO, Vector2(720, 1280))
	# The card takes the bottom bar's place too, so only the card is docked.
	var card_rect := (screen.get_node("%ChoiceCard") as Control).get_global_rect()
	assert_true(phone_rect.encloses(card_rect), "the card on screen")
	for button: String in ["%FleeButton", "%StayButton"]:
		assert_true((screen.get_node(button) as Control).size.y >= Phone.MIN_TAP_HEIGHT, button)
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()
