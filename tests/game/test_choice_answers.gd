## The choice card's title, line and named answers (issue #336).
extends "res://tests/test_case.gd"

const ChoiceAnswers := preload("res://src/game/choice_answers.gd")
const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")


func test_a_waiting_mutation_names_its_trait_on_the_card_and_the_buttons() -> void:
	var game := _old_game_with_a_mutation()
	var entry: Dictionary = game.tree_index.entry(game.tree, game.mutation.pending)
	var trait_name: String = entry["name"]
	var answers := ChoiceAnswers.buttons(game)
	assert_eq(answers["first"], "Keep %s" % trait_name)
	assert_eq(answers["second"], "Let %s go" % trait_name)
	var card := ChoiceAnswers.card(game)
	assert_eq(card["title"], "A few young were born with %s" % trait_name)
	assert_eq(card["line"], "%s It may not last." % entry["description"])


## On the three trees a mutation is an answer, which the old tree does not hold.
func test_on_the_three_trees_the_card_names_the_answer_of_the_mutation() -> void:
	var game := _game_with_a_mutation()
	var trait_name: String = game.three.name_of(game.mutation.pending)
	assert_eq(ChoiceAnswers.buttons(game)["first"], "Keep %s" % trait_name)
	var card := ChoiceAnswers.card(game)
	assert_eq(card["title"], "A few young were born with %s" % trait_name)
	assert_eq(card["line"], "It may not last.")


func test_the_card_never_holds_the_story_or_the_mutation_offer() -> void:
	var game := _game_with_a_mutation()
	var card := ChoiceAnswers.card(game)
	var story := Narration.text_of(game.last_story)
	for text: String in [card["title"], card["line"]]:
		assert_true(story.is_empty() or not text.contains(story), text)
		assert_true(not text.contains(game.mutation.passage), text)


## ChoiceGame's seed opens on an event over its start region.
func test_an_event_card_names_the_event_and_the_region_it_hits() -> void:
	var game := ChoiceGame.new_game()
	var event: Dictionary = game.events[game.pending_choice]
	var kind: Dictionary = game.event_types[event["event_id"]]
	var home: int = game.populations.keys()[0]
	var region: String = game.biome_name(game.region_map.regions[home]["biome"])
	var card := ChoiceAnswers.card(game)
	assert_eq(card["title"], "%s in the %s" % [kind["name"], region])
	assert_eq(card["line"], kind["description"])


## One refuge for the whole flight: the first button names it.
func test_flee_names_the_refuge_when_all_go_to_the_same_one() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	assert_true(game.can_flee(), "the species can flee its first event")
	var refuges: Array[int] = game.flight_refuges(game.events[game.pending_choice])
	assert_eq(refuges.size(), 1, "the species flees to one refuge")
	var refuge: String = game.biome_name(game.region_map.regions[refuges[0]]["biome"])
	assert_eq(ChoiceAnswers.buttons(game)["first"], "Flee to the %s" % refuge)
	var populations: Dictionary = game.populations.duplicate()
	ChoiceAnswers.buttons(game)
	ChoiceAnswers.card(game)
	assert_eq(game.populations, populations, "asking changes nothing")
	assert_true(game.flee())
	assert_true(game.populations.has(refuges[0]), "the flight goes where the button said")


func test_flee_keeps_the_beat_label_when_the_flight_splits() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var home: int = game.populations.keys()[0]
	game.events[game.pending_choice]["regions"] = [home]
	var refuges: Array[int] = game.flight_refuges(game.events[game.pending_choice])
	# The best refuge has room for one more only, so the rest go on to the next.
	game.populations[refuges[0]] = game.cap(refuges[0]) - 1
	refuges = game.flight_refuges(game.events[game.pending_choice])
	assert_true(game.can_flee(), "room for all")
	assert_true(refuges.size() >= 2, "the flight splits: %s" % [refuges])
	assert_eq(ChoiceAnswers.buttons(game)["first"], ChoiceAnswers.choice_beat(game)["flee"])


func test_no_choice_gives_no_card() -> void:
	var game := GameState.new_game(42, true)
	game.stay()
	assert_eq(ChoiceAnswers.card(game), {})


func _old_game_with_a_mutation() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.stay()
	OfferMutation.offer(game)
	assert_true(game.mutation.waits(game), "a mutation waits")
	return game


func _game_with_a_mutation() -> RefCounted:
	var game := OfferMutation.on_three_trees(GameState.new_game(3, true))
	assert_true(game.mutation.waits(game), "a mutation waits")
	return game
