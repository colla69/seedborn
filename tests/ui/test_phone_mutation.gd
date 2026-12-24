## The map screen with a mutation waiting, as a phone shows it. Beside
## test_phone_screens.gd, which is at the line limit lint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")
const Narration := preload("res://src/story/narration.gd")

const SEEDS := 6


## A mutation waiting on the map screen of each seed, after its opening story: the passage
## and its two answers fit, and the clock is held.
# Old tree: goes with its code
func test_the_map_screen_with_a_mutation_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		game.stay()
		OfferMutation.offer(game)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		await Phone.lay_out()
		var label := "seed %d" % seed_value
		assert_true(screen.get_node("%ChoiceCard").visible, label)
		assert_true(not screen.clock_runs(), label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(Phone.overlaps(screen), [] as Array[String], label)
		_assert_the_card_holds_only_the_choice(screen, game, label)
		phone.free()


## Issue #336: the card once copied the strip, the story's passage and the offer joined.
func _assert_the_card_holds_only_the_choice(
	screen: Control, game: RefCounted, label: String
) -> void:
	var trait_name: String = game.tree_index.entry(game.tree, game.mutation.pending)["name"]
	assert_true((screen.get_node("%ChoiceTitle") as Label).text.contains(trait_name), label)
	var card_text: String = (screen.get_node("%ChoiceText") as Label).text
	var story: String = Narration.text_of(game.last_story)
	assert_true(story.is_empty() or not card_text.contains(story), label)
	assert_true(not card_text.contains(game.mutation.passage), label)
	var strip: String = screen.get_node("%Story").text
	assert_eq(strip, story, "%s: the strip keeps the story, without the offer" % label)
