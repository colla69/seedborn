## When the story tells a passage: after a moment, and after QUIET_STORY_YEARS with none.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const StoryTiming := preload("res://src/game/story_timing.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEED := 42


## story_timing.gd keeps its own numbers of years, as game_state.gd preloads it.
func test_the_years_match_the_skip() -> void:
	assert_eq(StoryTiming.STEP_YEARS * GameState.SKIP_STEPS, GameState.SKIP_YEARS)
	assert_eq(StoryTiming.QUIET_STORY_YEARS, GameState.SKIP_YEARS)


## A population that dies out in a step is told at the end of that step, not at the end of
## the skip.
func test_a_moment_gives_a_passage_at_its_step() -> void:
	var game := _quiet_game()
	game.start_skip()
	# The steps before the moment's, so STORY_GATHER_YEARS have passed since the opening.
	@warning_ignore("integer_division")
	var moment_step: int = StoryTiming.STORY_GATHER_YEARS / StoryTiming.STEP_YEARS - 1
	assert_true(moment_step < GameState.SKIP_STEPS - 1, "the moment's step is the last")
	for step: int in moment_step:
		game.run_step(step)
	var told: int = game.story.count
	_add_doomed_population(game)
	game.run_step(moment_step)
	assert_eq(game.story.count, told + 1)


## With no moment, the next passage comes once QUIET_STORY_YEARS have passed, not before.
func test_a_quiet_passage_comes_after_quiet_story_years_and_none_before() -> void:
	var game := _quiet_game()
	var told: int = game.story.count
	@warning_ignore("integer_division")
	var steps: int = StoryTiming.QUIET_STORY_YEARS / StoryTiming.STEP_YEARS
	for step: int in steps - 1:
		game.run_step(0)
		assert_eq(game.story.count, told, "told after %d years" % game.story.years)
	game.run_step(0)
	assert_eq(game.story.count, told + 1)


## A moment right after a passage waits for STORY_GATHER_YEARS, three inner steps, and a
## second moment in that time is told in the same passage.
func test_two_moments_within_the_gather_window_give_one_passage() -> void:
	var game := _quiet_game()
	var told: int = game.story.count
	game._log(GameState.HISTORY_REGION, "Gained a land")
	game.story.after_action(game)
	assert_eq(game.story.count, told, "told before STORY_GATHER_YEARS")
	_add_doomed_population(game)
	game.run_step(0)
	assert_eq(game.story.count, told, "told before STORY_GATHER_YEARS")
	@warning_ignore("integer_division")
	var steps: int = StoryTiming.STORY_GATHER_YEARS / StoryTiming.STEP_YEARS
	for step: int in steps - 1:
		game.run_step(0)
	assert_eq(game.story.count, told + 1)
	game.run_step(0)
	assert_eq(game.story.count, told + 1, "a second passage with no new moment")


## Seed 5 told "Long years passed…" at the tap of an unlock, before any years had passed,
## in a passage that said nothing of the unlock. An action's moment waits for the next
## inner step and is told in its passage.
func test_an_action_tells_no_passage_at_its_tap() -> void:
	var game := _quiet_game()
	var told: int = game.story.count
	# Past STORY_GATHER_YEARS since the last passage, short of a quiet passage.
	for step: int in GameState.SKIP_STEPS - 1:
		game.run_step(step)
	assert_eq(game.story.count, told, "a passage with no moment")
	game._log(GameState.HISTORY_EVOLVE, "Unlocked a trait")
	game.story.after_action(game)
	assert_eq(game.story.count, told, "a passage at the tap of an action")
	game.run_step(0)
	assert_eq(game.story.count, told + 1, "the action's moment was not told at the next step")


## A choice opened by an action is told at once, since the player must read it.
func test_an_untold_choice_is_told_after_an_action() -> void:
	var game := _quiet_game()
	game.pending_choice = GameState.NO_CHOICE
	game.story.tell(game, game.turn)
	var told: int = game.story.count
	assert_true(not game.events.is_empty(), "seed %d has no event" % SEED)
	game.pending_choice = 0
	game.story.after_action(game)
	assert_eq(game.story.count, told + 1)


## A species that died out in an early step kept no end passage: a moment later in the
## skip told an empty passage over it.
func test_the_end_passage_stays_after_later_moments() -> void:
	var game := _quiet_game()
	game.populations = {game.populations.keys()[0]: 0}
	game.run_step(0)
	assert_true(not game.last_story.is_empty(), "no end told")
	game._log(GameState.HISTORY_EVENT, "A storm ends")
	game.run_step(1)
	assert_true(not game.last_story.is_empty(), "the end passage was wiped")


## The species dies out one step after a passage, inside the gather window: the end is
## told at once, since no later step comes to tell it, and the book needs its closing line.
func test_a_death_inside_the_gather_window_is_told_at_once() -> void:
	var game := _quiet_game()
	game.start_skip()
	for step: int in GameState.SKIP_STEPS - 1:
		game.run_step(step)
	game.story.tell(game, game.turn)
	game.populations = {game.populations.keys()[0]: 0}
	game.run_step(GameState.SKIP_STEPS - 1)
	game.finish_skip()
	assert_true(game.narration.has_ended(), "no end told")
	assert_eq(game.last_story.size(), 1)
	assert_eq(game.last_story[0]["fact"], "species_gone")


## Each passage told lands in the record the book reads, in the order it was told.
func test_every_passage_is_in_the_record_in_order() -> void:
	var game := GameState.new_game(SEED, true)
	var told: Array[Array] = [game.last_story.duplicate()]
	for _turn: int in 12:
		if game.populations.is_empty():
			break
		var count: int = game.story.count
		ScriptedPlay.play_turn(game)
		assert_true(game.story.count > count, "a skip told no passage")
		told.append(game.last_story.duplicate())
	var beats: Array = game.narration.record.filter(
		func(e: Dictionary) -> bool: return e["kind"] == Narration.RECORD_BEAT
	)
	var passage := -1
	var turn := 0
	for beat: Dictionary in beats:
		assert_true(beat["passage"] >= passage, "passage %d after %d" % [beat["passage"], passage])
		assert_true(beat["turn"] >= turn, "turn %d after %d" % [beat["turn"], turn])
		passage = beat["passage"]
		turn = beat["turn"]
	# The record keeps a beat's own line in "text" and, when the passage changed it, the
	# passage's wording in TOLD.
	var texts := beats.map(
		func(b: Dictionary) -> String: return b.get(MomentPassage.TOLD, b["text"])
	)
	for story: Array in told:
		for beat: Dictionary in story:
			assert_true(texts.has(beat["text"]), "not in the record: %s" % beat["text"])


## A new game without rivals. Its steps have no moment of their own: only a skip's end
## starts events and opens choices.
func _quiet_game() -> RefCounted:
	var game := GameState.new_game(SEED, true)
	game.rivals = [] as Array[Dictionary]
	return game


## Puts an empty population in a free region, so it dies out in the next step.
func _add_doomed_population(game: RefCounted) -> void:
	for region_id: int in game._region_names:
		if not game.populations.has(region_id):
			game.populations[region_id] = 0
			return
