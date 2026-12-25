## The mutation a skip offers now and then: keep it or let it go.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Mutation := preload("res://src/game/mutation.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")

const SKIPS := 100


func test_the_same_seed_offers_the_same_mutations() -> void:
	var first := _offers(_mutable(42, true))
	assert_eq(first, _offers(_mutable(42, true)))
	assert_true(first.size() > 0, "seed 42 offers a mutation in %d skips" % SKIPS)
	assert_true(first.size() * 2 < SKIPS, "about one skip in ten offers one: %d" % first.size())
	var other := _offers(_mutable(43, false))
	assert_true(first != other, "another seed, other mutations")


## The drawn trait is a free level 1 answer of the group the mutation is offered to, one
## that the group does not hold yet.
func test_a_mutation_is_a_free_answer_of_its_group() -> void:
	for seed_value: int in 6:
		var game := OfferMutation.on_three_trees(
			GameState.new_game(seed_value, seed_value % 2 == 0)
		)
		var id: String = game.mutation.pending
		var biome: String = game.mutation.pending_biome
		assert_true(game.three.groups.free_answers(biome).has(id), "seed %d" % seed_value)
		assert_true(not ThreeTreeGame.holds(game.three, id, biome), "seed %d" % seed_value)


func test_keep_gives_the_answer_at_no_cost() -> void:
	var game := _offered()
	var id: String = game.mutation.pending
	var biome: String = game.mutation.pending_biome
	var points: int = game.evolution_points
	assert_true(game.mutation.keep(game))
	assert_true(ThreeTreeGame.holds(game.three, id, biome), "kept")
	assert_eq(game.evolution_points, points, "no EP")
	assert_eq(game.mutation.pending, Mutation.NONE)
	assert_true(game.history[-1]["text"].contains("Kept"), game.history[-1]["text"])


func test_let_it_go_changes_nothing_but_the_history() -> void:
	var game := _offered()
	var id: String = game.mutation.pending
	var biome: String = game.mutation.pending_biome
	var held: Array[String] = game.three.growth.held().duplicate()
	var points: int = game.evolution_points
	var populations: Dictionary = game.populations.duplicate()
	assert_true(game.mutation.let_go(game))
	assert_true(not ThreeTreeGame.holds(game.three, id, biome), "not given")
	assert_eq(game.three.growth.held(), held)
	assert_eq(game.evolution_points, points)
	assert_eq(game.populations, populations)
	assert_true(game.history[-1]["text"].contains("Let a mutation go"), game.history[-1]["text"])
	assert_true(not game.mutation.keep(game), "answered once")


## While the mutation waits, the group can come to hold the answer another way. Then it can
## no longer be kept a second time for free. A mutation may offer an answer that the
## tree does not offer yet, so the test gives it to the group straight.
func test_a_mutation_the_group_already_holds_cannot_be_kept() -> void:
	var game := _offered()
	var id: String = game.mutation.pending
	var biome: String = game.mutation.pending_biome
	game.three.give(biome, id)
	assert_true(ThreeTreeGame.holds(game.three, id, biome), "held another way")
	var points: int = game.evolution_points
	assert_true(not game.mutation.waits(game), "the offer is gone")
	assert_true(not game.mutation.keep(game))
	assert_eq(game.evolution_points, points, "nothing given twice")
	assert_eq(game.mutation.shown(game), [] as Array[Dictionary], "the strip drops the offer")


## The story follows the answer: a line of its own for keep and for let go, named after
## the trait, and a beat the voice says.
func test_the_story_follows_the_answer() -> void:
	for answer: String in [Mutation.KEPT, Mutation.LET_GO]:
		var game := _offered()
		var offer: Array[Dictionary] = game.mutation.told
		assert_eq(offer[0]["fact"], Mutation.OFFER)
		var trait_name: String = game.three.name_of(game.mutation.pending)
		if answer == Mutation.KEPT:
			game.mutation.keep(game)
		else:
			game.mutation.let_go(game)
		var told: Array[Dictionary] = game.mutation.shown(game)
		assert_eq(told.size(), 1, answer)
		assert_eq(told[0]["fact"], answer)
		assert_true(game.mutation.passage.contains(trait_name), game.mutation.passage)
		assert_eq(told[0]["text"], game.mutation.passage)
		assert_true(not (told[0]["spoken"] as String).is_empty(), answer)


## ChoiceGame's seed announces an event before the first turn: its choice comes first.
func test_a_mutation_waits_while_an_event_choice_waits() -> void:
	var game := ChoiceGame.new_game()
	OfferMutation.grow_until_mutable(game)
	OfferMutation.offer(game)
	assert_true(game.pending_choice != GameState.NO_CHOICE, "the game waits on its event")
	assert_true(not game.mutation.waits(game))
	assert_true(not game.mutation.keep(game))
	game.stay()
	assert_true(game.mutation.waits(game))


## The clock never runs a skip while the mutation waits, and runs on once it is answered.
func test_the_map_holds_the_clock_while_a_mutation_waits() -> void:
	var game := _offered()
	var turn: int = game.turn
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var trait_name: String = game.three.name_of(game.mutation.pending)
	assert_true(screen.get_node("%ChoiceCard").visible, "Keep / Let go")
	assert_eq((screen.get_node("%FleeButton") as Button).text, "Keep %s" % trait_name)
	assert_eq((screen.get_node("%StayButton") as Button).text, "Let %s go" % trait_name)
	assert_true(not screen.get_node("%Story").text.contains(game.mutation.passage), "the card asks")
	assert_true(not screen.clock_runs(), "the clock waits")
	screen.pass_time(60.0)
	assert_eq(game.turn, turn, "no years pass while the mutation waits")
	var id: String = game.mutation.pending
	var biome: String = game.mutation.pending_biome
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(ThreeTreeGame.holds(game.three, id, biome), "kept")
	_close_moment(screen)
	assert_true(not screen.get_node("%ChoiceCard").visible)
	assert_true(screen.clock_runs(), "the clock runs again")
	assert_true(screen.get_node("%Story").text.contains(game.mutation.passage), "the kept line")
	assert_eq(game.mutation.told[0]["fact"], Mutation.KEPT)
	screen.free()


## The line after the answer follows the story it was told with, and leaves the strip
## once the next passage is told.
func test_the_answer_line_leaves_with_the_next_passage() -> void:
	var game := _offered()
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.get_node("%FleeButton").pressed.emit()
	_close_moment(screen)
	var kept_line: String = game.mutation.passage
	assert_eq(game.mutation.shown(game).size(), 1, "the kept line follows its story")
	game.story.tell(game, game.turn)
	assert_true(game.mutation.shown(game).is_empty(), "a new passage ends the kept line")
	screen._show_story()
	assert_true(not screen.get_node("%Story").text.contains(kept_line), kept_line)
	screen.free()


## Taps the evolution moment a kept mutation plays to its end, and closes it.
func _close_moment(screen: Control) -> void:
	var moment: Control = screen.get_node("EvolutionMoment")
	moment.tap()
	moment.tap()


## The skip numbers that offered a mutation, with the trait, over SKIPS skips.
func _offers(game: RefCounted) -> Dictionary:
	for skip: int in SKIPS:
		game.turn += 1
		game.mutation.open(game)
	var traits := {}
	for skip: int in game.mutation.offers:
		traits[skip] = game.mutation.offers[skip]["trait"]
	return traits


## A new game whose event is answered and whose trees grew until a group has a free
## answer for a mutation to give.
func _mutable(seed_value: int, mild: bool) -> RefCounted:
	var game := GameState.new_game(seed_value, mild)
	if game.pending_choice != GameState.NO_CHOICE:
		game.stay()
	OfferMutation.grow_until_mutable(game)
	return game


## Seed 42 with its event answered and a mutation waiting.
func _offered() -> RefCounted:
	return OfferMutation.on_three_trees(GameState.new_game(42, true))
