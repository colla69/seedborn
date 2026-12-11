## The map screen with a mutation waiting, as a phone shows it. Beside
## test_phone_screens.gd, which is at the line limit lint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")

const SEEDS := 6


## A mutation waiting on the map screen of each seed, after its opening story: the passage
## and its two answers fit, and the clock is held.
func test_the_map_screen_with_a_mutation_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		game.stay()
		OfferMutation.offer(game)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		await Phone.lay_out()
		var label := "seed %d" % seed_value
		assert_true(screen.get_node("%ChoiceButtons").visible, label)
		assert_true(not screen.clock_runs(), label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(Phone.hexes_under_the_story(screen, game), [] as Array[int], label)
		phone.free()
