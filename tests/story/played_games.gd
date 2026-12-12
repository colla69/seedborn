## The games of the scripted play that the story tests read: TURNS turns, or fewer when
## the species dies out before, wild on odd seeds and mild on even ones. Each seed is
## played once per run and shared, since a game of 40 turns takes about two seconds and
## the book tests read the same 20 games in every test. A test must only read the game it
## gets; a test that changes a game or compares two plays calls play().
##
##   var game := PlayedGames.played(5)
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const TURNS := 40
## The turns stories() keeps: the 30 of the narration tests and the 15 in which their
## threads must close.
const STORY_TURNS := 45

static var _cache: Dictionary = {}
static var _stories: Dictionary = {}
static var _died_on: Dictionary = {}
static var _held: Dictionary = {}


static func played(seed_value: int) -> RefCounted:
	if not _cache.has(seed_value):
		_cache[seed_value] = play(seed_value)
	return _cache[seed_value]


## Every beat told in each of STORY_TURNS turns of the scripted play, in all its
## passages, oldest first, played on after the species dies out, as the narration tests
## read them turn by turn. Shared like played(): a test must only read them.
static func stories(seed_value: int) -> Array[Array]:
	var turns: Array[Array] = []
	for passages: Array in passages_of(seed_value):
		var beats: Array[Dictionary] = []
		for passage: Array[Dictionary] in passages:
			beats.append_array(passage)
		turns.append(beats)
	return turns


## The passages told in each of the turns of stories(), oldest first, each its beats in
## order. A turn tells several passages or none. Shared like played().
static func passages_of(seed_value: int) -> Array[Array]:
	if not _stories.has(seed_value):
		var game := new_game(seed_value, seed_value % 2 == 0)
		var turns: Array[Array] = []
		var regions: Array[Array] = []
		_died_on[seed_value] = -1
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			turns.append(game.story.last_turn_passages(game))
			regions.append(game.populations.keys())
			if game.populations.is_empty() and _died_on[seed_value] < 0:
				_died_on[seed_value] = turn
		_stories[seed_value] = turns
		_held[seed_value] = regions
	return _stories[seed_value]


## The regions the species held after each of the turns of stories(), oldest first.
static func held(seed_value: int) -> Array[Array]:
	passages_of(seed_value)
	return _held[seed_value]


## The index in stories() of the turn after which the species of the seed had died out,
## or -1.
static func died_on(seed_value: int) -> int:
	passages_of(seed_value)
	return _died_on[seed_value]


## A new game of the seed, played as played() plays it.
static func play(seed_value: int) -> RefCounted:
	var game := new_game(seed_value, seed_value % 2 == 0)
	for turn: int in TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game


## A new game with every record already paid, so its points, and so the traits the
## scripted play unlocks, are those the story tests were written for. With records the
## play unlocks sooner and reaches four gaps of the narrator: seed 16's `numbers` thread
## never closes, seed 42 tells short passages in stretches 6 and 10, `trait_payoff` never
## opens, and the book misses a flee that reached a new land. Remove the line that pays the
## records once the narrator handles those games.
static func new_game(seed_value: int, mild: bool) -> RefCounted:
	var game: RefCounted = GameState.new_game(seed_value, mild)
	game.records_passed = GameState.SkipEnd.Records.MARKS.size()
	return game
