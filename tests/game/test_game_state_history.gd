extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const Instinct := preload("res://src/game/instinct.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")

## The choice seed announces an event over its start region before the first turn. The
## scripted game makes it end on the turn it strikes.
const EVENT_ENDS := 4
const NEIGHBOR := "spread_neighbor"


func test_a_scripted_game_leaves_one_entry_of_each_kind() -> void:
	var game := _scripted_game()
	var start: int = game.start_region
	var neighbor: int = game.get_meta(NEIGHBOR)
	var event := ChoiceGame.event_name(ChoiceGame.new_game())
	var history: Array[Dictionary] = game.history
	for entry: Dictionary in [
		_entry(1, "event", "%s announced: in about %s" % [event, GameState.years_text(3)], -1),
		_entry(4, "event", "%s hits %s" % [event, _name(game, start)], start),
		_entry(1, "points", "Record: 2,000 alive, +3 EP", -1),
		_entry(1, "points", "+5 EP: 2 base, 0 pressure, 3 records", -1),
		_entry(2, "points", "+2 EP: 2 base, 0 pressure", -1),
		_entry(4, "region", "Gained %s" % _name(game, neighbor), neighbor),
		_entry(
			4,
			"action",
			"Spread to %s: 2,200 went, 600 died on the way" % _name(game, neighbor),
			neighbor
		),
		_entry(4, "region", "Left %s" % _name(game, neighbor), neighbor),
		_entry(
			4, "action", "Moved to %s: 600 went, 200 died on the way" % _name(game, start), start
		),
		_entry(4, "evolve", "Unlocked %s for 5 EP" % _first_trait(game)["name"], -1),
		_entry(EVENT_ENDS, "event", "%s ends" % event, -1),
		_entry(EVENT_ENDS, "event", "Survivors: +4 EP", -1),
		_entry(EVENT_ENDS, "points", "+9 EP: 2 base, 0 pressure, 4 survivors, 3 records", -1),
	]:
		assert_true(history.has(entry), "missing %s" % entry)


func test_history_is_in_turn_order() -> void:
	var history: Array[Dictionary] = _scripted_game().history
	for index: int in range(1, history.size()):
		assert_true(history[index - 1]["turn"] <= history[index]["turn"], "entry %d" % index)


func test_the_same_seed_and_choices_give_the_same_history() -> void:
	assert_eq(_scripted_game().history, _scripted_game().history)


func test_a_population_that_dies_out_is_logged_as_lost() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var region: int = game.region_map.regions[game.start_region]["neighbors"][0]
	var never := FitTraits.none()
	never.merge({"id": "never", "name": "Never", "tier": 1})
	game.tree = [never]
	game.unlocked = ["never"] as Array[String]
	game.populations = {region: 100}
	game.end_turn()
	assert_true(game.history.has(_entry(1, "region", "Lost %s" % _name(game, region), region)))


func test_a_refused_action_logs_nothing() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = 0
	var start: int = game.start_region
	var neighbor := BoxedIn.foreign_neighbor(game, start)
	var before: Array[Dictionary] = game.history.duplicate()
	assert_true(not game.spread(start, neighbor), "no points to spread")
	assert_true(not game.move(start, neighbor), "no points to move")
	assert_eq(game.history, before)


## End turns to turn 4, when the event hits; spread, move back, unlock; then on to turn 8.
func _scripted_game() -> RefCounted:
	# Old tree: goes with its code
	var game := OpenMap.all_open(ChoiceGame.new_game(false))
	# The taps are what this script checks, so the instinct must not claim or move first.
	game.set_mood(Instinct.HOLD)
	# The event lasts one turn: a longer one could leave no survivors of four.
	game.events[game.pending_choice]["end_turn"] = EVENT_ENDS
	for turn: int in 3:
		game.end_turn()
	# Rivals move later in the game, so the test reads the neighbor of the spread from here.
	var neighbor := _neighbor(game)
	game.set_meta(NEIGHBOR, neighbor)
	assert_true(game.spread(game.start_region, neighbor), "spread")
	assert_true(game.move(neighbor, game.start_region), "move")
	assert_true(game.unlock(_first_trait(game)["id"]), "unlock")
	for turn: int in 4:
		game.end_turn()
	return game


## The start region's first neighbor out of the event's path that no rival holds.
static func _neighbor(game: RefCounted) -> int:
	var hit: Array = game.events[0]["regions"]
	for neighbor: int in game.region_map.regions[game.start_region]["neighbors"]:
		if not hit.has(neighbor) and game.rival_at(neighbor) == GameState.NO_RIVAL:
			return neighbor
	return GameState.NO_REGION


static func _name(game: RefCounted, region_id: int) -> String:
	return game.biome_name(game.region_map.regions[region_id]["biome"])


## The first tier 1 trait of the game's tree that the species may unlock in its start region.
static func _first_trait(game: RefCounted) -> Dictionary:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and entry.get("needs_region", []).is_empty():
			return entry
	return {}


## The choice seed announces an event over its start region before the first turn.
func test_an_answered_choice_is_logged() -> void:
	var game := ChoiceGame.new_game()
	var event := ChoiceGame.event_name(game)
	assert_true(game.stay())
	var stayed := _entry(1, "action", "Stayed for the %s" % event, GameState.NO_REGION)
	assert_eq(game.history.back(), stayed)


static func _entry(turn: int, kind: String, text: String, region: int) -> Dictionary:
	return {"turn": turn, "kind": kind, "text": text, "region": region}
