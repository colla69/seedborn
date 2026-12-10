## The mutation a skip offers now and then: keep it or let it go.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Mutation := preload("res://src/game/mutation.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")

const SKIPS := 100


func test_the_same_seed_offers_the_same_mutations() -> void:
	var first := _offers(GameState.new_game(42, true))
	assert_eq(first, _offers(GameState.new_game(42, true)))
	assert_true(first.size() > 0, "seed 42 offers a mutation in %d skips" % SKIPS)
	assert_true(first.size() * 2 < SKIPS, "about one skip in ten offers one: %d" % first.size())
	assert_true(first != _offers(GameState.new_game(43, false)), "another seed, other mutations")


## The drawn trait is one the species could unlock next: not its own, not closed, and its
## parent unlocked.
func test_a_mutation_is_a_trait_the_species_could_unlock_next() -> void:
	for seed_value: int in 6:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		OfferMutation.offer(game)
		var id: String = game.mutation.pending
		assert_true(Mutation.candidates_of(game).has(id), "seed %d" % seed_value)
		assert_true(not game.unlocked.has(id))
		var parents: Array = game.tree_index.entry(game.tree, id).get("after", [])
		assert_true(parents.is_empty() or parents.any(game.unlocked.has))
		assert_true(game.node_state(id) != GameState.NodeState.CLOSED)


func test_candidates_leave_out_closed_traits_and_those_without_a_parent() -> void:
	var game := GameState.new_game(42, true)
	var candidates := Mutation.candidates_of(game)
	for entry: Dictionary in game.tree:
		var id: String = entry["id"]
		var parents: Array = entry.get("after", [])
		var parent_held := parents.is_empty() or parents.any(game.unlocked.has)
		var open: bool = (
			not game.unlocked.has(id) and game.node_state(id) != GameState.NodeState.CLOSED
		)
		assert_eq(candidates.has(id), parent_held and open, id)


func test_keep_unlocks_the_trait_at_no_cost_and_it_counts_for_the_next() -> void:
	var game := _offered()
	var id: String = game.mutation.pending
	var points: int = game.evolution_points
	var other: String = Mutation.candidates_of(game).filter(func(c: String) -> bool: return c != id)[0]
	var cost_before: int = game.cost(other)
	assert_true(game.mutation.keep(game))
	assert_true(game.unlocked.has(id))
	assert_eq(game.evolution_points, points, "no EP")
	assert_eq(game.cost(other), cost_before + GameState.COST_PER_UNLOCK)
	assert_eq(game.mutation.pending, Mutation.NONE)
	assert_true(game.history[-1]["text"].contains("Kept"), game.history[-1]["text"])


func test_let_it_go_changes_nothing_but_the_history() -> void:
	var game := _offered()
	var unlocked: Array[String] = game.unlocked.duplicate()
	var points: int = game.evolution_points
	var populations: Dictionary = game.populations.duplicate()
	assert_true(game.mutation.let_go(game))
	assert_eq(game.unlocked, unlocked)
	assert_eq(game.evolution_points, points)
	assert_eq(game.populations, populations)
	assert_true(game.history[-1]["text"].contains("Let a mutation go"), game.history[-1]["text"])
	assert_true(not game.mutation.keep(game), "answered once")


## Seed 42 announces a volcano before the first turn: its choice comes first.
func test_a_mutation_waits_while_an_event_choice_waits() -> void:
	var game := GameState.new_game(42, true)
	OfferMutation.offer(game)
	assert_true(game.pending_choice != GameState.NO_CHOICE, "seed 42 waits on its volcano")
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
	assert_true(screen.get_node("%ChoiceButtons").visible, "Keep it / Let it go")
	assert_eq((screen.get_node("%FleeButton") as Button).text, "Keep it")
	assert_eq((screen.get_node("%StayButton") as Button).text, "Let it go")
	assert_true(screen.get_node("%Story").text.contains(game.mutation.passage))
	assert_true(not screen.clock_runs(), "the clock waits")
	screen.pass_time(60.0)
	assert_eq(game.turn, turn, "no years pass while the mutation waits")
	var id: String = game.mutation.pending
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(game.unlocked.has(id), "kept")
	assert_true(not screen.get_node("%ChoiceButtons").visible)
	assert_true(screen.clock_runs(), "the clock runs again")
	screen.free()


## The skip numbers that offered a mutation, with the trait, over SKIPS skips.
func _offers(game: RefCounted) -> Dictionary:
	for skip: int in SKIPS:
		game.turn += 1
		game.mutation.open(game)
	var traits := {}
	for skip: int in game.mutation.offers:
		traits[skip] = game.mutation.offers[skip]["trait"]
	return traits


## Seed 42 with its volcano answered and a mutation waiting.
func _offered() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.stay()
	OfferMutation.offer(game)
	return game
