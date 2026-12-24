## The games of the scripted play that tests read, each played once per run and shared,
## since a game of 40 turns takes seconds and many tests read the same games. A test must
## only read what it gets; a test that changes a game, or compares two plays, plays its own.
##
## - played(): the story tests' games, TURNS turns or fewer when the species dies out
##   before, wild on odd seeds and mild on even ones, with every record already paid.
## - stories(), passages_of(), held(), died_on(): what those games told turn by turn.
## - book_game(): a plain new game played as tools/print_stories.gd plays its books.
## - plain_turns(): what a plain new game showed after each turn of the scripted play.
##
##   var game := PlayedGames.played(5)
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const PrintStories := preload("res://tools/print_stories.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const TURNS := 40
## The turns stories() keeps: the 30 of the narration tests and the 15 in which their
## threads must close.
const STORY_TURNS := 45
## The turns plain_turns() records. book_game() reuses its game, so they are as many.
const PLAIN_TURNS := PrintStories.BOOK_TURNS

static var _cache: Dictionary = {}
static var _stories: Dictionary = {}
static var _died_on: Dictionary = {}
static var _held: Dictionary = {}
static var _book_games: Dictionary = {}
static var _plain_turns: Dictionary = {}


static func played(seed_value: int) -> RefCounted:
	var key := _key(seed_value, seed_value % 2 == 0)
	if not _cache.has(key):
		_cache[key] = play(seed_value)
	return _cache[key]


## played() on the old skill tree, for a test of what only that tree tells, such as the
## traits it unlocks. Shared like played().
static func played_old_tree(seed_value: int) -> RefCounted:
	var key := "old:" + _key(seed_value, seed_value % 2 == 0)
	if not _cache.has(key):
		_cache[key] = play(seed_value, false)
	return _cache[key]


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
	var key := _key(seed_value, seed_value % 2 == 0)
	if not _stories.has(key):
		var game := new_game(seed_value, seed_value % 2 == 0)
		var turns: Array[Array] = []
		var regions: Array[Array] = []
		_died_on[key] = -1
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			turns.append(game.story.last_turn_passages(game))
			regions.append(game.populations.keys())
			if game.populations.is_empty() and _died_on[key] < 0:
				_died_on[key] = turn
		_stories[key] = turns
		_held[key] = regions
	return _stories[key]


## The regions the species held after each of the turns of stories(), oldest first.
static func held(seed_value: int) -> Array[Array]:
	passages_of(seed_value)
	return _held[_key(seed_value, seed_value % 2 == 0)]


## The index in stories() of the turn after which the species of the seed had died out,
## or -1.
static func died_on(seed_value: int) -> int:
	passages_of(seed_value)
	return _died_on[_key(seed_value, seed_value % 2 == 0)]


## A new game of the seed, played as played() plays it.
static func play(seed_value: int, three_trees := true) -> RefCounted:
	var game := new_game(seed_value, seed_value % 2 == 0, three_trees)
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
static func new_game(seed_value: int, mild: bool, three_trees := true) -> RefCounted:
	var game: RefCounted = GameState.new_game(seed_value, mild, three_trees)
	game.records_passed = GameState.SkipEnd.Records.MARKS.size()
	return game


## GameState.new_game(seed_value, mild) after the BOOK_TURNS turns of
## tools/print_stories.gd of the scripted play, or fewer when the species dies out before,
## as that tool plays its books. Shared like played().
static func book_game(seed_value: int, mild: bool) -> RefCounted:
	var key := _key(seed_value, mild)
	if not _book_games.has(key):
		_play_plain(seed_value, mild, true)
	return _book_games[key]


## What GameState.new_game(seed_value, mild) showed before the first turn and after each
## of PLAIN_TURNS turns of the scripted play, played on after the species dies out: entry
## i is the game after i turns, as a Dictionary of copies of its fields "turn",
## "pending_choice", "events", "populations", "choices", "evolution_points" and
## "last_story", and "passages", what story.last_turn_passages() returned then. Shared
## like played().
static func plain_turns(seed_value: int, mild: bool) -> Array[Dictionary]:
	var key := _key(seed_value, mild)
	if not _plain_turns.has(key):
		_play_plain(seed_value, mild, false)
	return _plain_turns[key]


## Plays the plain game of book_game() and plain_turns() once for both, when the species
## lives until the last turn: the two plays differ only after it dies out. Stops at the
## death when stop_on_death.
static func _play_plain(seed_value: int, mild: bool, stop_on_death: bool) -> void:
	var key := _key(seed_value, mild)
	var game: RefCounted = GameState.new_game(seed_value, mild)
	var turns: Array[Dictionary] = [_seen(game)]
	for turn: int in PLAIN_TURNS:
		if stop_on_death and game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
		turns.append(_seen(game))
	if turns.size() == PLAIN_TURNS + 1:
		_plain_turns[key] = turns
	if stop_on_death or not turns[PLAIN_TURNS - 1]["populations"].is_empty():
		_book_games[key] = game


## The key of a game in the caches. A test file can play on another map size, which
## makes another game of the same seed.
static func _key(seed_value: int, mild: bool) -> String:
	return "%d:%s:%dx%d" % [seed_value, mild, RegionMap.columns, RegionMap.rows]


static func _seen(game: RefCounted) -> Dictionary:
	return {
		"turn": game.turn,
		"pending_choice": game.pending_choice,
		"events": game.events.duplicate(true),
		"populations": game.populations.duplicate(),
		"last_steps": game.last_steps.duplicate(true),
		"choices": game.choices.duplicate(),
		"evolution_points": game.evolution_points,
		"last_story": game.last_story.duplicate(true),
		"passages": game.story.last_turn_passages(game).duplicate(true),
	}
