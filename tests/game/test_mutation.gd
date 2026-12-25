## The mutation a skip offers now and then: keep it or let it go.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Mutation := preload("res://src/game/mutation.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")

const SKIPS := 100


func test_the_same_seed_offers_the_same_mutations() -> void:
	# Old tree: goes with its code
	var first := _offers(GameState.new_game(42, true, false))
	# Old tree: goes with its code
	assert_eq(first, _offers(GameState.new_game(42, true, false)))
	assert_true(first.size() > 0, "seed 42 offers a mutation in %d skips" % SKIPS)
	assert_true(first.size() * 2 < SKIPS, "about one skip in ten offers one: %d" % first.size())
	# Old tree: goes with its code
	var other := _offers(GameState.new_game(43, false, false))
	assert_true(first != other, "another seed, other mutations")


## The drawn trait is one the species could unlock next: not its own, not closed, and its
## parent unlocked.
func test_a_mutation_is_a_trait_the_species_could_unlock_next() -> void:
	for seed_value: int in 6:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		OfferMutation.offer(game)
		var id: String = game.mutation.pending
		assert_true(Mutation.candidates_of(game).has(id), "seed %d" % seed_value)
		assert_true(not game.unlocked.has(id))
		var parents: Array = game.tree_index.entry(game.tree, id).get("after", [])
		assert_true(parents.is_empty() or parents.any(game.unlocked.has))
		assert_true(game.node_state(id) != GameState.NodeState.CLOSED)


func test_candidates_leave_out_closed_traits_and_those_without_a_parent() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var candidates := Mutation.candidates_of(game)
	for entry: Dictionary in game.tree:
		var id: String = entry["id"]
		var parents: Array = entry.get("after", [])
		var parent_held := parents.is_empty() or parents.any(game.unlocked.has)
		var open: bool = (
			not game.unlocked.has(id) and game.node_state(id) != GameState.NodeState.CLOSED
		)
		assert_eq(candidates.has(id), parent_held and open, id)


## The Spark of Mind ends chapter 1, so only the player chooses it: a mutation never offers
## it, not even once a tier 5 parent is held.
func test_a_mutation_never_offers_the_spark_of_mind() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	for entry: Dictionary in game.tree:
		if entry["tier"] == TraitGenerator.TOP_TIER:
			game.unlocked.append(entry["id"])
			break
	assert_true(not Mutation.candidates_of(game).has(TraitCatalog.SPARK_ID))


func test_keep_unlocks_the_trait_at_no_cost_and_it_counts_for_the_next() -> void:
	var game := _offered()
	var id: String = game.mutation.pending
	var points: int = game.evolution_points
	var tier: int = game.tree_index.entry(game.tree, id)["tier"]
	var same_tier: Array = game.tree.filter(
		func(entry: Dictionary) -> bool:
			return (
				entry["tier"] == tier and entry["id"] != id and not game.unlocked.has(entry["id"])
			)
	)
	# Two held traits of the tier, so the kept one is the last at the base price.
	game.unlocked.append(same_tier[0]["id"])
	game.unlocked.append(same_tier[1]["id"])
	var other: String = same_tier[2]["id"]
	assert_eq(game.cost(other), GameState.TIER_COSTS[tier])
	assert_true(game.mutation.keep(game))
	assert_true(game.unlocked.has(id))
	assert_eq(game.evolution_points, points, "no EP")
	assert_eq(game.cost(other), GameState.TIER_COSTS[tier] + GameState.TIER_STEP_COSTS[tier])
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


## While the mutation waits, the Evolve button still opens the tree. A trait the player
## takes there can no longer be kept a second time for free.
func test_a_mutation_the_species_took_in_the_tree_cannot_be_kept() -> void:
	var game := _offered_where(
		func(g: RefCounted) -> bool: return g.can_unlock(g.mutation.pending) == ""
	)
	var id: String = game.mutation.pending
	assert_true(game.unlock(id), "taken in the tree")
	assert_true(not game.mutation.waits(game), "the offer is gone")
	assert_true(not game.mutation.keep(game))
	assert_eq(game.unlocked.count(id), 1, "unlocked once")
	assert_eq(game.mutation.shown(game), [] as Array[Dictionary], "the strip drops the offer")


## A trait taken in the tree that closes the mutation's trait, its other side of an "or"
## choice, leaves no mutation to keep.
func test_a_mutation_closed_in_the_tree_cannot_be_kept() -> void:
	var game := _offered_where(func(g: RefCounted) -> bool: return not _rival_of(g).is_empty())
	var id: String = game.mutation.pending
	var rival := _rival_of(game)
	assert_true(game.unlock(rival), "the other side taken in the tree")
	assert_true(not game.mutation.keep(game))
	assert_true(not game.unlocked.has(id), "both sides of the choice never")


## The offer, and the line after each answer, has a spoken form the voice says.
func test_every_mutation_line_has_a_spoken_form_of_as_many_sentences() -> void:
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mutation.LINES_PATH))
	for kind: String in [Mutation.OFFER, Mutation.KEPT, Mutation.LET_GO]:
		assert_true(lines[kind].size() >= 3, kind)
		for line: Dictionary in lines[kind]:
			var spoken: String = line["spoken"]
			assert_eq(spoken.count(". "), (line["text"] as String).count(". "), spoken)
			assert_true(not spoken.is_empty(), kind)


## The story follows the answer: a line of its own for keep and for let go, named after
## the trait, and a beat the voice says.
func test_the_story_follows_the_answer() -> void:
	for answer: String in [Mutation.KEPT, Mutation.LET_GO]:
		var game := _offered()
		var offer: Array[Dictionary] = game.mutation.told
		assert_eq(offer[0]["fact"], Mutation.OFFER)
		var trait_name: String = game.tree_index.entry(game.tree, game.mutation.pending)["name"]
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
	var trait_name: String = game.tree_index.entry(game.tree, game.mutation.pending)["name"]
	assert_true(screen.get_node("%ChoiceCard").visible, "Keep / Let go")
	assert_eq((screen.get_node("%FleeButton") as Button).text, "Keep %s" % trait_name)
	assert_eq((screen.get_node("%StayButton") as Button).text, "Let %s go" % trait_name)
	assert_true(not screen.get_node("%Story").text.contains(game.mutation.passage), "the card asks")
	assert_true(not screen.clock_runs(), "the clock waits")
	screen.pass_time(60.0)
	assert_eq(game.turn, turn, "no years pass while the mutation waits")
	var id: String = game.mutation.pending
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(game.unlocked.has(id), "kept")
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


## A game with plenty of EP and a mutation waiting for which found holds, over seeds and
## skips. Every mutation that does not fit is kept.
func _offered_where(found: Callable) -> RefCounted:
	for seed_value: int in 20:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, true, false)
		if game.pending_choice != GameState.NO_CHOICE:
			game.stay()
		game.evolution_points = 9999
		for i: int in 30:
			OfferMutation.offer(game)
			if game.mutation.waits(game) and found.call(game):
				return game
			# Kept mutations grow the tree, so the deeper traits come up too.
			game.mutation.keep(game)
	push_error("no mutation found")
	return null


## A trait the species can take now that closes the waiting mutation's trait, or "".
func _rival_of(game: RefCounted) -> String:
	var id: String = game.mutation.pending
	var excludes: Array = game.tree_index.entry(game.tree, id).get("excludes", [])
	for other: String in excludes:
		if game.can_unlock(other) == "":
			return other
	return ""


## Seed 42 with its volcano answered and a mutation waiting.
func _offered() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.stay()
	OfferMutation.offer(game)
	return game
