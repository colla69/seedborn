## The story of the species' enemies: the predator and rival threads, and the choice of a
## rival met (issue #139).
extends "res://tests/test_case.gd"

const Book := preload("res://src/story/book.gd")
const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Passage := preload("res://src/story/passage.gd")
const PrintStories := preload("res://tools/print_stories.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const PlayedGames := preload("res://tests/played_games.gd")

const SEEDS := 20
const TURNS := 40
## Region 1 of the 6-wide map neighbors 0, 2, 6 and 7; region 2 also neighbors 3 and 8,
## which do not border region 1, so the species has room to move away.
const SPECIES_REGION := 2
const RIVAL_REGION := 1


func test_a_predator_thread_opens_and_closes_in_a_scripted_game() -> void:
	assert_true(_seeds_where_thread_opens_and_closes("predator") > 0)


func test_a_rival_thread_opens_and_closes_in_a_scripted_game() -> void:
	assert_true(_seeds_where_thread_opens_and_closes("rival") > 0)


## Predators already down to the fewest when the species arrives did not starve on it: the
## thread must not close as starved (review of #178).
func test_predators_at_the_fewest_on_arrival_are_not_told_starved() -> void:
	var game := _game_meeting_a_rival()
	game.rivals = [] as Array[Dictionary]
	game.predators = {SPECIES_REGION: {"kind": game.predator_kinds.keys()[0], "count": 1}}
	for turn: int in 6:
		var count_before: int = game.predators[SPECIES_REGION]["count"]
		game.end_turn()
		for beat: Dictionary in game.last_story:
			if beat["fact"] == "predator_starved":
				assert_true(count_before > GameState.PREDATOR_MIN, "turn %d: %s" % [turn, beat])


func test_the_rival_choice_opens_on_the_first_meeting_only() -> void:
	var game := _game_meeting_a_rival()
	game.end_turn()
	assert_eq(game.contact.pending, 0)
	assert_eq(_choice_facts(game), [Narration.RIVAL_CHOICE_FACT] as Array[String])
	assert_true(game.contact.move_away(game))
	game.populations[SPECIES_REGION] = 20
	game.end_turn()
	assert_eq(game.contact.pending, GameState.NO_RIVAL)
	assert_eq(_choice_facts(game), [] as Array[String])


func test_the_choice_beat_has_both_answers_with_the_rival_named_in_text_only() -> void:
	var game := _game_meeting_a_rival()
	game.end_turn()
	var is_choice := func(b: Dictionary) -> bool: return b["fact"] == Narration.RIVAL_CHOICE_FACT
	var beat: Dictionary = game.last_story.filter(is_choice)[0]
	for label: String in ["fight", "no_fight", "move_away", "no_move_away"]:
		assert_true(not beat[label].is_empty(), label)
	assert_true(beat["text"].contains("Testlings"), beat["text"])
	assert_true(not beat["spoken"].contains("Testlings"), beat["spoken"])


func test_a_fight_attacks_the_rival_at_no_cost() -> void:
	var game := _game_meeting_a_rival()
	game.end_turn()
	var points: int = game.evolution_points
	assert_true(game.contact.fight(game))
	assert_eq(game.evolution_points, points)
	assert_true(game.populations.has(RIVAL_REGION), "the species, which fits better, won")
	assert_true(not game.rivals[0]["populations"].has(RIVAL_REGION))
	assert_eq(game.contact.answers[0], game.contact.FOUGHT)
	assert_eq(game.contact.pending, GameState.NO_RIVAL)


func test_moving_away_takes_the_border_away_from_the_rival() -> void:
	var game := _game_meeting_a_rival()
	game.end_turn()
	assert_true(game.contact.move_away(game))
	assert_true(game.contact.borders(game, 0).is_empty(), "%s" % [game.populations])
	assert_true(not game.populations.is_empty())
	assert_true(game.rivals[0]["populations"].has(RIVAL_REGION), "the rival stays")
	assert_eq(game.contact.answers[0], game.contact.MOVED_AWAY)


func test_the_answers_lead_to_different_games() -> void:
	var fought := _game_meeting_a_rival()
	var moved := _game_meeting_a_rival()
	fought.end_turn()
	moved.end_turn()
	fought.contact.fight(fought)
	moved.contact.move_away(moved)
	assert_true(fought.populations != moved.populations)


## The rival's fight is told: its peak names the rival, and a later turn closes it.
func test_a_lost_fight_with_a_rival_is_told() -> void:
	var game := _game_meeting_a_rival()
	game.unlocked = ["fits", "never"] as Array[String]
	game.three._changed()
	# Toughness weighs 3 in defence: the rival's defence outweighs the species' attack.
	game.trait_entries.append(
		{"id": "shell", "name": "Shell", "tier": 1, "stats": {"toughness": 200}}
	)
	game.rivals[0]["traits"].append("shell")
	game.end_turn()
	assert_true(game.contact.fight(game))
	game.end_turn()
	var facts: Array = game.last_story.map(func(b: Dictionary) -> String: return b["fact"])
	assert_true(facts.has("rival_fight_lost"), "%s" % [facts])


func test_a_species_a_rival_ends_gets_an_end_with_that_cause() -> void:
	var game := _lost_to_rival()
	assert_true(game.populations.is_empty(), "the rival ended the species")
	var ends: Array = game.narration.record.filter(
		func(e: Dictionary) -> bool: return e.get("thread", "") == Narration.END_THREAD
	)
	assert_eq(ends.size(), 1)
	assert_eq(ends[0]["fact"], "rival_took_land")


## The book of a species a rival ended tells a fight's outcome and ends with that cause,
## not with a closing line that names none (review of #178).
func test_the_book_of_a_species_a_rival_ended_tells_the_fight_and_the_cause() -> void:
	var game := _lost_to_rival()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	var told: Array[Dictionary] = Book.sentences(game)
	var rival_peaks: Array = game.narration.record.filter(
		func(e: Dictionary) -> bool: return e.get("thread", "") == "rival" and e["beat"] == "peak"
	)
	var texts: Array = told.map(func(s: Dictionary) -> String: return s["text"])
	var fight_lines: Array[String] = []
	for peak: Dictionary in rival_peaks:
		for line: String in data["fights"].get(peak["fact"], []):
			fight_lines.append(line.replace("{rival}", peak["slots"]["rival"]))
	var fights_told: Array = fight_lines.filter(func(line: String) -> bool: return texts.has(line))
	assert_true(not fights_told.is_empty(), "the book tells no fight with a rival")
	assert_true(data["closing_by_end"]["rival_took_land"].has(told.back()["text"]))


## A game a rival ends: a stronger rival beside the species' only region takes it. Scripted
## seeds that a rival ends changed with nearly every rule (seed 287 last) and none up to
## 278 does on the tests' map, so the fight is set up.
func _lost_to_rival() -> RefCounted:
	var game := FightGame.make(["fits", "never"], ["fits"])
	game.rivals[0]["populations"][FightGame.RIVAL_REGION] = 6000
	# Still, so the species keeps its one region: its instinct would spread out of the box.
	game.instinct_acts = false
	game.end_turn()
	# The species meets the rival and fights, and loses: the book has a fight to tell.
	assert_true(game.contact.fight(game), "the species fights the rival it met")
	# One skip with free land about lets the story tell the fight. Boxed in from then on, the
	# rival's instinct has only the species' land to take.
	game.end_turn()
	FightGame.box_in(game)
	for turn: int in TURNS:
		game.end_turn()
		if game.populations.is_empty():
			break
	return game


## Seed 141 said "The other kind kept its distance." twice in a stretch: two rivals told
## rival_land_ours, and both of its spoken lines end with that sentence. The second beat
## speaks only what the passage has not said yet.
func test_two_rivals_closing_on_one_case_say_its_shared_sentence_once() -> void:
	var narration: RefCounted = GameState.new_game(5, true).narration
	var case: Dictionary = {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	for thread: Dictionary in data["threads"]:
		for each: Dictionary in thread["beats"].get("close", []):
			if each["fact"] == "rival_land_ours":
				case = each
	assert_true(not case.is_empty(), "no case rival_land_ours")
	if case.is_empty():
		return
	var beats: Array[Dictionary] = []
	for subject: int in 2:
		var thread := {"id": "rival", "subject": subject, "slots": {"rival": "Quopax%d" % subject}}
		beats.append(narration._beat(thread, case))
	var spoken: Array = Passage.sentences_of(Narration.spoken_of(beats))
	for sentence: String in spoken:
		assert_eq(spoken.count(sentence), 1, Narration.spoken_of(beats))


## Two rivals that tell the same case in one stretch do not say the same line, since the
## spoken form names no rival (review of #178, seeds 1 and 141).
func test_no_spoken_passage_of_the_printed_seeds_says_a_line_twice() -> void:
	for mild: bool in [true, false]:
		var seeds: Array[int] = PrintStories.MILD_SEEDS if mild else PrintStories.WILD_SEEDS
		for seed_value: int in seeds:
			var turns := PlayedGames.plain_turns(seed_value, mild)
			for turn: int in range(1, PrintStories.STORY_TURNS + 1):
				var said: Dictionary = {}
				for beat: Dictionary in turns[turn]["last_story"]:
					for sentence: String in Passage.sentences_of(beat["spoken"]):
						var where := "seed %d, turn %d: %s" % [seed_value, turn, sentence]
						assert_true(not said.has(sentence), where)
						said[sentence] = true


## With fights by stats, a rival can win the same border fight again and again. Seed 27
## told "Once more it came to a fight with the Quopax. They lost it. Some of them died at
## the border." at stretches 9, 13 and 19 (review of #258): one game tells each fight
## sentence once at most.
func test_no_printed_game_tells_a_fight_sentence_twice() -> void:
	var fights: Array[String] = [
		"rival_fight_lost", "rival_fight_won", "rival_land_theirs", "rival_land_ours"
	]
	for mild: bool in [true, false]:
		var seeds: Array[int] = PrintStories.MILD_SEEDS if mild else PrintStories.WILD_SEEDS
		for seed_value: int in seeds:
			var turns := PlayedGames.plain_turns(seed_value, mild)
			var told: Dictionary = {}
			for turn: int in range(1, PrintStories.STORY_TURNS + 1):
				for passage: Array[Dictionary] in turns[turn]["passages"]:
					for beat: Dictionary in passage:
						if beat["thread"] != "rival" or not fights.has(beat["fact"]):
							continue
						var where := "seed %d, turn %d: %s" % [seed_value, turn, beat["text"]]
						assert_true(not told.has(beat["text"]), where)
						told[beat["text"]] = true


## A fight line holds for a fight by the species' attack or the rival's (enemy_facts.gd), so
## it must not say who attacked. "Again they went against the {rival}" was false when the
## rival attacked, and "Again the {rival} came at the border" when the species did (review
## of #258).
func test_no_fight_again_line_says_who_attacked() -> void:
	var said_by_one_side: Array[String] = [
		"went against", "came at", "came home", "held it", "attacked", "struck"
	]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	for thread: Dictionary in data["threads"]:
		for beat: String in Narration.BEATS:
			for case: Dictionary in thread["beats"].get(beat, []):
				if not ["rival_fight_lost", "rival_fight_won"].has(case["fact"]):
					continue
				for line: String in case.get("again", []):
					for words: String in said_by_one_side:
						assert_true(not line.contains(words), "%s: %s" % [case["fact"], line])


## The species in region 2 with 20 next to one rival in region 1 with 10, which it fits
## better: on level lands "fits" gives full fit and "never" takes it down.
func _game_meeting_a_rival() -> RefCounted:
	var game := FitTraits.level_lands(GameState.new_game(3, true))
	game.trait_entries = [
		FitTraits.full().merged({"id": "fits", "name": "Fits", "tier": 1}),
		FitTraits.none().merged({"id": "never", "name": "Never", "tier": 1}),
	]
	game.unlocked = ["fits"] as Array[String]
	game.starting_count = 1
	game.predators = {}
	game.populations = {SPECIES_REGION: 20}
	var rival := {
		"name": "Testlings",
		"traits": ["fits", "never"],
		"home": RIVAL_REGION,
		"populations": {RIVAL_REGION: 10}
	}
	game.rivals = [rival] as Array[Dictionary]
	FightGame.give_trees(game)
	game.contact.answers = {}
	game.contact.pending = GameState.NO_RIVAL
	return OpenMap.home_everywhere(game)


static func _choice_facts(game: RefCounted) -> Array[String]:
	var facts: Array[String] = []
	for beat: Dictionary in game.last_story:
		if beat["fact"] == Narration.RIVAL_CHOICE_FACT:
			facts.append(beat["fact"])
	return facts


## The seeds of the scripted play in which a thread of the id opens and later closes.
static func _seeds_where_thread_opens_and_closes(thread_id: String) -> int:
	var found := 0
	for seed_value: int in SEEDS:
		var turns := PlayedGames.plain_turns(seed_value, seed_value % 2 == 0)
		var opened := false
		for turn: int in range(1, TURNS + 1):
			var seen: Dictionary = turns[turn]
			for beat: Dictionary in seen["last_story"]:
				if beat["thread"] != thread_id:
					continue
				opened = opened or beat["beat"] == "open"
				if opened and beat["beat"] == "close":
					found += 1
					break
			if found > 0 or seen["populations"].is_empty():
				break
		if found > 0:
			return found
	return found
