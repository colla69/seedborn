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


static func played(seed_value: int) -> RefCounted:
	if not _cache.has(seed_value):
		_cache[seed_value] = play(seed_value)
	return _cache[seed_value]


## The last_story of each of STORY_TURNS turns of the scripted play, played on after the
## species dies out, as the narration tests read them turn by turn. Shared like played():
## a test must only read them.
static func stories(seed_value: int) -> Array[Array]:
	if not _stories.has(seed_value):
		var game: RefCounted = GameState.new_game(seed_value, seed_value % 2 == 0)
		var turns: Array[Array] = []
		_died_on[seed_value] = -1
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			turns.append(game.last_story.duplicate(true))
			if game.populations.is_empty() and _died_on[seed_value] < 0:
				_died_on[seed_value] = turn
		_stories[seed_value] = turns
	return _stories[seed_value]


## The index in stories() of the turn after which the species of the seed had died out,
## or -1.
static func died_on(seed_value: int) -> int:
	stories(seed_value)
	return _died_on[seed_value]


## A new game of the seed, played as played() plays it.
static func play(seed_value: int) -> RefCounted:
	var game: RefCounted = GameState.new_game(seed_value, seed_value % 2 == 0)
	for turn: int in TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game
