## The choice an announced event hands the player: flee or stay.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const SteadyBeat := preload("res://src/story/steady_beat.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")
const PlayedGames := preload("res://tests/played_games.gd")

## Enough seeds for every case these tests look for. A game of 40 turns takes seconds, so
## more seeds make the suite slow without finding more.
const SEEDS := 6
## A whole-planet event is rare, so its search reaches further and stops at the first seed.
const RARE_SEEDS := 60
const TURNS := 40
const MAX_LABEL_WORDS := 4
const MAX_CHOICE_SENTENCES := 2


func test_a_choice_opens_exactly_when_an_event_on_a_held_region_is_announced() -> void:
	var opened := 0
	var announced_elsewhere := 0
	for seed_value: int in SEEDS:
		var turns := PlayedGames.plain_turns(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			var seen: Dictionary = turns[turn]
			var hitting := _announced_now(seen).filter(
				func(event: Dictionary) -> bool: return _hits_held(seen["populations"], event)
			)
			var label := "seed %d, turn %d" % [seed_value, seen["turn"]]
			if hitting.is_empty():
				assert_eq(seen["pending_choice"], GameState.NO_CHOICE, label)
				if not _announced_now(seen).is_empty():
					announced_elsewhere += 1
			else:
				assert_eq(seen["pending_choice"], seen["events"].find(hitting[0]), label)
				opened += 1
			if turns[turn + 1]["populations"].is_empty():
				break
	assert_true(opened > 0, "no choice opened")
	assert_true(announced_elsewhere > 0, "no event was announced away from the species")


func test_a_turn_ended_with_the_choice_waiting_stays() -> void:
	var game := _game_with_choice(func(_game: RefCounted) -> bool: return true)
	var event_index: int = game.pending_choice
	var turn: int = game.turn
	game.end_turn()
	assert_eq(game.turn, turn + 1)
	assert_eq(game.choices[event_index], GameState.STAYED)


func test_flee_moves_every_population_out_of_the_hit_regions_at_no_cost() -> void:
	var fled := 0
	for seed_value: int in SEEDS:
		var game := _game_with_choice(
			func(candidate: RefCounted) -> bool: return candidate.can_flee(), [seed_value]
		)
		if game == null:
			continue
		var event_index: int = game.pending_choice
		var event: Dictionary = game.events[event_index]
		var hit: Array = event["regions"]
		var before: Dictionary = game.populations.duplicate()
		var points: int = game.evolution_points
		var total: int = game.total_population()
		var label := "seed %d" % seed_value
		assert_true(game.flee(), label)
		fled += 1
		assert_eq(game.pending_choice, GameState.NO_CHOICE, label)
		assert_eq(game.choices[event_index], GameState.FLED, label)
		assert_eq(game.evolution_points, points, label)
		assert_eq(game.total_population(), total, label)
		for region_id: int in game.populations:
			# What does not fit the one refuge stays behind, as with a move, so a refuge
			# next to it is full.
			var refuges_full: bool = game.region_map.regions[region_id]["neighbors"].any(
				func(id: int) -> bool: return not hit.has(id) and game._room_in(id) <= 0
			)
			assert_true(
				not hit.has(region_id) or refuges_full, "%s: still in %d" % [label, region_id]
			)
			if not before.has(region_id):
				var from_hit: bool = game.region_map.regions[region_id]["neighbors"].any(
					func(id: int) -> bool: return hit.has(id) and before.has(id)
				)
				assert_true(from_hit, "%s: %d is not next to a hit region" % [label, region_id])
	assert_true(fled > 0, "no seed could flee")


func test_flee_goes_to_the_neighbor_with_the_best_fit() -> void:
	var game := _game_with_choice(func(candidate: RefCounted) -> bool: return candidate.can_flee())
	var event: Dictionary = game.events[game.pending_choice]
	var from: int = event["regions"].filter(func(id: int) -> bool: return game.populations.has(id))[0]
	var best := -1
	for neighbor: int in game.region_map.regions[from]["neighbors"]:
		if event["regions"].has(neighbor):
			continue
		# A flight never runs into a rival's region or land the species may not enter.
		if game.rival_at(neighbor) != GameState.NO_RIVAL or not game.is_open(neighbor):
			continue
		# Land it can live in comes first, then the best fit.
		if best < 0 or _flight_rank(game, neighbor) > _flight_rank(game, best):
			best = neighbor
	var size_there: int = game.populations.get(best, 0)
	game.flee()
	assert_true(game.populations.get(best, 0) > size_there, "nothing reached %d" % best)


func test_stay_changes_nothing_before_the_event() -> void:
	for seed_value: int in SEEDS:
		var first_choice := func(candidate: RefCounted) -> bool: return candidate.choices.is_empty()
		var game := _game_with_choice(first_choice, [seed_value])
		if game == null:
			continue
		var before: Dictionary = game.populations.duplicate()
		var points: int = game.evolution_points
		assert_true(game.stay(), "seed %d" % seed_value)
		assert_eq(game.populations, before, "seed %d" % seed_value)
		assert_eq(game.evolution_points, points, "seed %d" % seed_value)
		assert_eq(game.choices.values(), [GameState.STAYED], "seed %d" % seed_value)


func test_flee_cannot_be_picked_when_every_neighbor_is_hit() -> void:
	var game := _game_with_choice(func(_game: RefCounted) -> bool: return true)
	var event: Dictionary = game.events[game.pending_choice]
	for region_id: int in game.populations.keys():
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			if not event["regions"].has(neighbor):
				event["regions"].append(neighbor)
	var before: Dictionary = game.populations.duplicate()
	assert_true(not game.can_flee())
	assert_true(not game.flee())
	assert_eq(game.populations, before)
	assert_true(game.pending_choice != GameState.NO_CHOICE, "the choice still waits")


## An event over the start region of a BoxedIn seed, on turn 1: every neighbour is land of
## another biome, which the species does not reach without a step of a tree.
func test_flee_cannot_go_into_a_closed_region() -> void:
	var game: RefCounted = GameState.new_game(BoxedIn.seeds(1)[0], true)
	game.events = [
		{
			"event_id": "solar_flare",
			"start_turn": game.turn + 1,
			"end_turn": game.turn + 2,
			"regions": [game.start_region],
		}
	]
	game.pending_choice = 0
	assert_true(not game.can_flee(), "no neighbour is open")
	assert_true(not game.flee())
	assert_true(OpenMap.home_everywhere(game).can_flee(), "with the map open, it can flee")


func test_an_event_over_the_whole_planet_leaves_nowhere_to_flee() -> void:
	var game := _game_with_choice(
		func(candidate: RefCounted) -> bool:
			var event: Dictionary = candidate.events[candidate.pending_choice]
			return event["regions"].size() == candidate.region_map.regions.size(),
		range(RARE_SEEDS)
	)
	assert_true(game != null, "no seed announced an event over the whole planet")
	assert_true(not game.can_flee(), "the whole planet is hit")


func test_the_choice_beat_hands_two_short_answers() -> void:
	var sentence := RegEx.create_from_string(Narration.SENTENCE_END)
	var shown := 0
	for seed_value: int in SEEDS:
		var turns := PlayedGames.plain_turns(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			var seen: Dictionary = turns[turn]
			if seen["pending_choice"] != GameState.NO_CHOICE:
				var choice := _choice_beat(seen["last_story"])
				var label := "seed %d, turn %d: %s" % [seed_value, seen["turn"], choice]
				assert_true(not choice.is_empty(), label)
				assert_true(
					sentence.search_all(choice["text"]).size() <= MAX_CHOICE_SENTENCES, label
				)
				for answer: String in ["flee", "no_flee", "stay"]:
					assert_true(choice[answer].split(" ").size() <= MAX_LABEL_WORDS, label)
					assert_true(not choice[answer].contains("{"), label)
				shown += 1
			else:
				# The instinct flees a kind of event it remembers right after the story told
				# the choice, so that choice is told but already answered.
				var told := _choice_beat(seen["last_story"])
				assert_true(
					told.is_empty() or seen["choices"].get(told["subject"]) == GameState.FLED,
					"seed %d, turn %d" % [seed_value, seen["turn"]]
				)
			if turns[turn + 1]["populations"].is_empty():
				break
	assert_true(shown > 0, "no choice was told")


func test_the_flee_answer_says_so_when_there_is_nowhere_to_flee() -> void:
	var game := _game_with_choice(
		func(candidate: RefCounted) -> bool: return not candidate.can_flee()
	)
	var options: Array = _threads_choice()
	var no_flee: Array = options.map(func(option: Dictionary) -> String: return option["no_flee"])
	var flee: String = _choice_beat(game.last_story)["no_flee"]
	var slots: Dictionary = _choice_beat(game.last_story)["slots"]
	assert_true(
		no_flee.any(func(line: String) -> bool: return Narration._filled(line, slots) == flee), flee
	)


func test_the_beats_after_the_choice_follow_the_answer() -> void:
	var followed := {GameState.FLED: 0, GameState.STAYED: 0}
	for seed_value: int in SEEDS:
		var turns := PlayedGames.plain_turns(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			var seen: Dictionary = turns[turn + 1]
			for beat: Dictionary in seen["last_story"]:
				var answer: String = seen["choices"].get(beat["subject"], "")
				if beat["thread"] != "planet_event" or answer.is_empty():
					continue
				var label := "seed %d, turn %d: %s" % [seed_value, seen["turn"], beat]
				# A species that fled and went back, or stayed and left, gets the plain lines.
				var event: Dictionary = seen["events"][beat["subject"]]
				var in_path := _hits_held(seen["populations"], event)
				# A beat told in the skip saw the step it was told after. Once the species
				# went into the path or out of it in the skip, this test cannot tell which.
				var steps: Array = seen["last_steps"]
				if steps.any(
					func(step: Dictionary) -> bool: return _hits_held(step, event) != in_path
				):
					continue
				var holds := in_path == (answer == GameState.STAYED)
				if beat["beat"] == "build" or beat["beat"] == "peak":
					assert_eq(beat["fact"].ends_with(answer), holds, label)
					if holds:
						followed[answer] += 1
				if beat["beat"] == "close" and answer == GameState.FLED and holds:
					assert_eq(beat["fact"], "event_over_fled", label)
			if seen["populations"].is_empty():
				break
	assert_true(followed[GameState.FLED] > 0, "no beat followed a flight")
	assert_true(followed[GameState.STAYED] > 0, "no beat followed a stay")


## The stay lines say they are in the event's path. On the choice seed the species stays
## for its first event and then leaves the path on its own, so the plain event lines must
## tell the rest.
func test_the_stay_lines_wait_for_the_species_to_be_in_the_path() -> void:
	var game := ChoiceGame.new_game()
	var index: int = game.pending_choice
	game.stay()
	var hit: Array = game.events[index]["regions"]
	var outside: Callable = func(id: int) -> bool: return not hit.has(id)
	var away: int = range(game.region_map.regions.size()).filter(outside)[0]
	game.populations = {away: 20}
	for turn: int in TURNS:
		game.end_turn()
		for beat: Dictionary in game.last_story:
			if beat["thread"] == "planet_event" and beat["subject"] == index:
				var label := "turn %d: %s" % [game.turn, beat]
				assert_true(not beat["fact"].ends_with(GameState.STAYED), label)
		if game.populations.is_empty():
			break


## The fled lines say they left the event's path. On the choice seed the species flees its
## first event and then goes back into a hit region, so the plain event lines must tell the
## rest.
func test_the_fled_lines_wait_for_the_species_to_be_out_of_the_path() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var index: int = game.pending_choice
	assert_true(game.flee(), "the choice seed can flee its first event")
	var hit: Array = game.events[index]["regions"]
	game.populations = {hit[0]: 20}
	# Still, so the species stays in the path: its instinct would lead it out by itself.
	game.instinct_acts = false
	for turn: int in TURNS:
		game.end_turn()
		for beat: Dictionary in game.last_story:
			if beat["thread"] == "planet_event" and beat["subject"] == index:
				var label := "turn %d: %s" % [game.turn, beat]
				assert_true(not beat["fact"].ends_with(GameState.FLED), label)
		if game.populations.is_empty():
			break


## On seed 42 a second volcano's choice opens over the Plains while the first volcano's
## thread is still open there: no turn may tell the older thread on those names again.
## A beat that names nothing, such as a quiet line or the species' range, takes no names,
## and neither does a return beat: it tells the player's step, not a thread's story.
func test_no_beat_is_told_on_names_a_newer_thread_took() -> void:
	var game := GameState.new_game(42, true)
	var owner := {}
	for turn: int in TURNS:
		ScriptedPlay.play_turn(game)
		for passage: Array[Dictionary] in game.story.last_turn_passages(game):
			for beat: Dictionary in passage:
				if beat["slots"].is_empty() or beat["thread"] == Narration.RETURN_THREAD:
					continue
				# A tie moment names the rival of its subject, the rival thread's own subject.
				if beat["thread"] in MomentBeats.TIE_THREADS:
					continue
				var key := "%s:%d" % [beat["thread"], beat["subject"]]
				var slots := str(beat["slots"])
				if beat["beat"] == "open":
					owner[slots] = key
				var label := "turn %d: %s" % [game.turn, beat]
				# The steady line opens no thread: it may name a land whose own thread told it.
				if beat["thread"] == SteadyBeat.THREAD:
					var region_owner: String = owner.get(slots, "")
					assert_true(
						region_owner.is_empty() or region_owner.ends_with(":%d" % beat["subject"]),
						label
					)
					continue
				assert_eq(owner.get(slots, key), key, label)
		if game.populations.is_empty():
			break


func test_the_same_seed_and_choices_give_the_same_text_and_game() -> void:
	for seed_value: int in SEEDS:
		var first := _played(seed_value)
		assert_eq(_played(seed_value), first, "seed %d" % seed_value)


func _played(seed_value: int) -> Array:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0)
	var record: Array = [Narration.text_of(game.last_story)]
	for turn: int in TURNS:
		ScriptedPlay.play_turn(game)
		record.append(Narration.text_of(game.last_story))
	record.append([game.populations, game.evolution_points, game.choices, game.turn])
	return record


## The events whose announcement came with the last turn, or with new_game() on turn 1,
## in a turn of PlayedGames.plain_turns().
static func _announced_now(seen: Dictionary) -> Array:
	var turn: int = seen["turn"]
	return seen["events"].filter(
		func(event: Dictionary) -> bool:
			if turn == 1:
				return event["start_turn"] <= 1 + GameState.ANNOUNCE_TURNS
			return event["start_turn"] == turn + GameState.ANNOUNCE_TURNS
	)


static func _hits_held(populations: Dictionary, event: Dictionary) -> bool:
	return event["regions"].any(func(id: int) -> bool: return populations.has(id))


static func _choice_beat(last_story: Array[Dictionary]) -> Dictionary:
	for beat: Dictionary in last_story:
		if beat["fact"] == Narration.CHOICE_FACT:
			return beat
	return {}


static func _threads_choice() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	for kind: Dictionary in data["threads"]:
		if kind.has("choice"):
			return kind["choice"]
	return []


## The scripted game of the seed, played until a choice waits that wanted accepts, or
## null when none does in TURNS turns. Of several seeds, the first seed that has one.
static func _flight_rank(game: RefCounted, region_id: int) -> Vector2i:
	return Vector2i(1 if game.lives_in(region_id) else 0, game.fit(region_id))


static func _game_with_choice(wanted: Callable, seeds: Array = range(SEEDS)) -> RefCounted:
	for each: int in seeds:
		var game := OpenMap.all_open(GameState.new_game(each, each % 2 == 0))
		for turn: int in TURNS:
			if game.pending_choice != GameState.NO_CHOICE and wanted.call(game):
				return game
			ScriptedPlay.play_turn(game)
			if game.populations.is_empty():
				break
	return null
