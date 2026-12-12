extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

## On seed 42 the species starts in region 4, and a volcano hits regions 4, 5 and 9 from
## turn 4. Region 3, a neighbor of region 4, is Deep Caves.
const START := 4
const NEIGHBOR := 3
const VOLCANO_ENDS := 4


func test_a_scripted_game_leaves_one_entry_of_each_kind() -> void:
	var game := _scripted_game()
	var history: Array[Dictionary] = game.history
	for entry: Dictionary in [
		_entry(1, "event", "Volcano announced: in about %s" % GameState.years_text(3), -1),
		_entry(4, "event", "Volcano hits Plains", START),
		_entry(1, "points", "Record: 2,000 alive, +3 EP", -1),
		_entry(1, "points", "+6 EP: 3 base, 0 pressure, 3 records", -1),
		_entry(2, "points", "+3 EP: 3 base, 0 pressure", -1),
		_entry(4, "region", "Gained Deep Caves", NEIGHBOR),
		_entry(4, "action", "Spread to Deep Caves: 2,000 went, 500 died on the way", NEIGHBOR),
		_entry(4, "region", "Left Deep Caves", NEIGHBOR),
		_entry(4, "action", "Moved to Plains: 1,500 went, 300 died on the way", START),
		_entry(4, "evolve", "Unlocked %s for 5 EP" % _first_trait(game)["name"], -1),
		_entry(VOLCANO_ENDS, "event", "Volcano ends", -1),
		_entry(VOLCANO_ENDS, "event", "Survivors: +4 EP", -1),
		_entry(VOLCANO_ENDS, "points", "+7 EP: 3 base, 0 pressure, 4 survivors", -1),
	]:
		assert_true(history.has(entry), "missing %s" % entry)


func test_history_is_in_turn_order() -> void:
	var history: Array[Dictionary] = _scripted_game().history
	for index: int in range(1, history.size()):
		assert_true(history[index - 1]["turn"] <= history[index]["turn"], "entry %d" % index)


func test_the_same_seed_and_choices_give_the_same_history() -> void:
	assert_eq(_scripted_game().history, _scripted_game().history)


func test_a_population_that_dies_out_is_logged_as_lost() -> void:
	var game := GameState.new_game(42, true)
	var never := FitTraits.none()
	never.merge({"id": "never", "name": "Never", "tier": 1})
	game.tree = [never]
	game.unlocked = ["never"] as Array[String]
	game.populations = {NEIGHBOR: 100}
	game.end_turn()
	assert_true(game.history.has(_entry(1, "region", "Lost Deep Caves", NEIGHBOR)))


func test_a_refused_action_logs_nothing() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = 0
	var before: Array[Dictionary] = game.history.duplicate()
	assert_true(not game.spread(START, NEIGHBOR), "no points to spread")
	assert_true(not game.move(START, NEIGHBOR), "no points to move")
	assert_eq(game.history, before)


## End turns to turn 4, when the volcano hits; spread, move back, unlock; then on to turn 8.
func _scripted_game() -> RefCounted:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	# The volcano lasts one turn: its cut of births would leave no survivors of four.
	game.events[0]["end_turn"] = VOLCANO_ENDS
	for turn: int in 3:
		game.end_turn()
	assert_true(game.spread(START, NEIGHBOR), "spread")
	assert_true(game.move(NEIGHBOR, START), "move")
	assert_true(game.unlock(_first_trait(game)["id"]), "unlock")
	for turn: int in 4:
		game.end_turn()
	return game


## The first tier 1 trait of the game's tree that the species may unlock in its start region.
static func _first_trait(game: RefCounted) -> Dictionary:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and entry.get("needs_region", []).is_empty():
			return entry
	return {}


## Seed 42 announces a volcano over its start region before the first turn.
func test_an_answered_choice_is_logged() -> void:
	var game := GameState.new_game(42, true)
	assert_true(game.stay())
	var stayed := _entry(1, "action", "Stayed for the Volcano", GameState.NO_REGION)
	assert_eq(game.history.back(), stayed)


static func _entry(turn: int, kind: String, text: String, region: int) -> Dictionary:
	return {"turn": turn, "kind": kind, "text": text, "region": region}
