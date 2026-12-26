## The moments of the species' ties with its rivals (issue #286): a neighbour met, land
## first shared, a bond formed and ended, and neighbours that turn competitors, each noted
## on the check where it happens, once, and told by the narrator in the passage after it.
extends "res://tests/test_case.gd"

const Bond := preload("res://src/game/bond.gd")
const Book := preload("res://src/story/book.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const Narration := preload("res://src/story/narration.gd")
const Niche := preload("res://src/game/niche.gd")
const RivalTies := preload("res://src/game/rival_ties.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
## The Loners: neighbours of the species in its own region, whose highest stat is Stealth.
const LONERS := 1
const LONER_STATS := {"stealth": 100, "senses": 90, "speed": 80}


func test_a_neighbour_met_and_land_shared_are_noted_once() -> void:
	var game := _game()
	game.ties.check(game)
	assert_eq(_facts(game), [RivalTies.NEIGHBOUR_MET, RivalTies.SHARED])
	assert_eq(game.ties.moments[0]["rival"], LONERS)
	game.ties.check(game)
	assert_eq(game.ties.moments.size(), 2, "the second check notes nothing new")
	assert_true(_history_has(game, "Met the Loners as neighbours"), "in the history")


func test_a_competitor_is_no_neighbour_met() -> void:
	var game := _game()
	game.ties.check(game)
	var competitors: Array = game.ties.moments.filter(
		func(moment: Dictionary) -> bool: return moment["rival"] == 0
	)
	assert_eq(competitors, [], "the Testlings border the species, but as competitors")


func test_a_bond_formed_names_the_stat_each_side_gains() -> void:
	var game := _game()
	game.ties.check(game)
	game.bond.turns[LONERS] = Bond.BOND_TURNS
	game.ties.check(game)
	var formed: Dictionary = game.ties.moments.back()
	assert_eq(formed["fact"], RivalTies.BOND_FORMED)
	assert_eq(formed["slots"], {"rival": "Loners", "gain": "stealth", "give": "toughness"})
	game.ties.check(game)
	assert_eq(game.ties.moments.size(), 3, "told once while it holds")


func test_a_bond_ends_apart_when_they_share_no_land() -> void:
	var game := _game()
	game.bond.turns[LONERS] = Bond.BOND_TURNS
	game.ties.check(game)
	game.bond.turns[LONERS] = 0
	game.ties.check(game)
	assert_eq(_facts(game).back(), RivalTies.BOND_ENDED_APART)


func test_neighbours_turn_competitors_once_and_the_bond_ends_as_rivals() -> void:
	var game := _game()
	game.bond.turns[LONERS] = Bond.BOND_TURNS
	game.ties.check(game)
	FightGame.set_rival_traits(game, LONERS, ["fits"])
	game.ties.check(game)
	assert_eq(_facts(game).back(), RivalTies.TURNED_COMPETITOR, "the bond still holds")
	game.bond.count_turn(game)
	game.ties.check(game)
	assert_eq(_facts(game).back(), RivalTies.BOND_ENDED_RIVALS)
	var turned := _facts(game).filter(
		func(fact: String) -> bool: return fact == RivalTies.TURNED_COMPETITOR
	)
	assert_eq(turned.size(), 1)


## A rival whose niche swings back and forth would tell the same sentences again, and the
## book tells each sentence once.
func test_a_rival_that_turns_back_and_forth_is_told_turning_and_bonding_once() -> void:
	var game := _game()
	var neighbour_traits: Array = game.rivals[LONERS]["traits"].duplicate()
	for swing: int in 2:
		game.bond.turns[LONERS] = Bond.BOND_TURNS
		game.ties.check(game)
		game.bond.turns[LONERS] = 0
		FightGame.set_rival_traits(game, LONERS, ["fits"])
		game.ties.check(game)
		FightGame.set_rival_traits(game, LONERS, neighbour_traits.duplicate())
		game.ties.check(game)
	for fact: String in [
		RivalTies.TURNED_COMPETITOR, RivalTies.BOND_FORMED, RivalTies.BOND_ENDED_RIVALS
	]:
		var told := _facts(game).filter(func(each: String) -> bool: return each == fact)
		assert_eq(told.size(), 1, fact)
	var bonds: Array = game.history.filter(
		func(entry: Dictionary) -> bool:
			return str(entry["text"]).contains("Bonded with the Loners")
	)
	assert_eq(bonds.size(), 2, "the history keeps every bond")


## A passage full with other beats leaves a moment out: it waits for the next passage.
func test_a_moment_put_back_is_taken_again() -> void:
	var game := _game()
	game.ties.check(game)
	var first: Array[Dictionary] = game.ties.take_untold()
	assert_eq(game.ties.take_untold(), [] as Array[Dictionary], "taken once")
	game.ties.put_back(LONERS, RivalTies.SHARED)
	game.ties.put_back(LONERS, RivalTies.NEIGHBOUR_MET)
	assert_eq(game.ties.take_untold(), first, "both back, oldest first")


func test_the_turn_to_competitors_is_noted_before_the_fight_it_starts() -> void:
	var game := _game()
	game.end_turn()
	FightGame.set_rival_traits(game, LONERS, ["fits"])
	game.end_turn()
	var turned := _history_index(game, "The Loners became competitors")
	var fight := maxi(
		_history_index(game, "against the Loners"), _history_index(game, "to the Loners")
	)
	assert_true(turned >= 0, "noted")
	assert_true(fight > turned, "before the fight for the shared land")


func test_each_moment_is_told_once_on_the_turn_it_happens() -> void:
	var game := _game()
	for turn: int in Bond.BOND_TURNS:
		game.end_turn()
	FightGame.set_rival_traits(game, LONERS, ["fits"])
	game.end_turn()
	game.end_turn()
	for moment: Dictionary in game.ties.moments:
		var told: Array = game.narration.record.filter(
			func(entry: Dictionary) -> bool:
				return entry["kind"] == Narration.RECORD_BEAT and entry["fact"] == moment["fact"]
		)
		assert_eq(told.size(), 1, moment["fact"])
		# A moment at a skip's end waits for the next skip's first passage, as every moment
		# within STORY_GATHER_YEARS of the last passage does.
		var late: int = told[0]["turn"] - moment["turn"]
		assert_true(late == 0 or late == 1, "%s told %d turns late" % [moment["fact"], late])
		assert_true(not str(told[0]["text"]).contains("{"), "slots filled: %s" % told[0]["text"])
	var facts := _facts(game)
	for fact: String in [RivalTies.BOND_FORMED, RivalTies.TURNED_COMPETITOR]:
		assert_true(facts.has(fact), fact)


func test_the_book_keeps_the_bond_and_the_turn_to_competitors() -> void:
	var game := _game()
	for turn: int in Bond.BOND_TURNS:
		game.end_turn()
	FightGame.set_rival_traits(game, LONERS, ["fits"])
	game.end_turn()
	var book := " ".join(Book.chapter_one(game))
	for entry: Dictionary in game.narration.record:
		if entry["kind"] != Narration.RECORD_BEAT:
			continue
		var kept: bool = entry["thread"] == "ties"
		if kept or entry["thread"] == "neighbour":
			assert_eq(book.contains(entry["text"]), kept, entry["text"])


## FightGame's species in SPECIES_REGION beside rival 0, the Testlings, its competitors,
## and the Loners, rival LONERS, its neighbours, in SPECIES_REGION with it.
func _game() -> RefCounted:
	var game := FightGame.make(["fits"], ["fits"])
	var loner := {"id": "loner", "name": "Loner", "tier": 1, "requires": {}}
	loner["stats"] = LONER_STATS
	game.trait_entries.append(loner)
	var loners := {"name": "Loners", "traits": ["loner"], "home": SPECIES_REGION}
	loners["populations"] = {SPECIES_REGION: 10}
	game.rivals.append(loners)
	FightGame.give_trees(game)
	assert_true(Niche.is_neighbour(game, LONERS), "the Loners are neighbours")
	return game


func _facts(game: RefCounted) -> Array:
	return game.ties.moments.map(func(moment: Dictionary) -> String: return moment["fact"])


func _history_has(game: RefCounted, text: String) -> bool:
	return _history_index(game, text) >= 0


func _history_index(game: RefCounted, text: String) -> int:
	for index: int in game.history.size():
		if str(game.history[index]["text"]).contains(text):
			return index
	return -1
