## Prints the stories of a fixed list of seeds, for the review's story check.
## Run it with ./scripts/stories.sh.
extends SceneTree

const Story := preload("res://src/evolution/story.gd")
const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const Book := preload("res://src/story/book.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const STORY_TURNS := 20
const BOOK_TURNS := 40
## The seed whose book is also printed after its species is made to die out, since no
## fixed seed dies out within BOOK_TURNS turns of the scripted play.
const DYING_SEED := 42
const DYING_TURNS := 20

## Picked once so their planets lie far apart from each other and every chemistry shows
## at least twice (tests/tools/test_print_stories.gd). Keep the list fixed, so stories
## from two commits can be compared line by line. The mild seeds were picked again on
## 28 Nov 2026, when mild became the softened wild planet: any two of their mild planets
## differ by 5 or more, counting level steps plus 2 for a different liquid.
const MILD_SEEDS: Array[int] = [5, 175, 36, 117, 38, 226, 27, 42, 100, 339]
const WILD_SEEDS: Array[int] = [1, 141, 580, 993, 47, 227, 688, 275, 14, 326]


func _initialize() -> void:
	_print_all(MILD_SEEDS, true)
	_print_all(WILD_SEEDS, false)
	var book := dying_book_of(DYING_SEED, true)
	print("== seed %d (mild), dies out after %d turns ==" % [DYING_SEED, DYING_TURNS])
	print("-- book: %d words --" % Book.word_count(book))
	for paragraph: String in book:
		print(paragraph)
	quit()


func _print_all(seeds: Array[int], mild: bool) -> void:
	for world_seed in seeds:
		print("== seed %d (%s) ==" % [world_seed, "mild" if mild else "wild"])
		for line in Story.tell(world_seed, mild):
			print(line)
		print("-- turns --")
		for line: String in turn_stories(world_seed, mild):
			print(line)
		var book := book_of(world_seed, mild)
		print("-- book: %d words --" % Book.word_count(book))
		for paragraph: String in book:
			print(paragraph)


## Chapter 1 of the book after BOOK_TURNS turns of the scripted play, or fewer when the
## species dies out before.
static func book_of(world_seed: int, mild: bool) -> Array[String]:
	var game := GameState.new_game(world_seed, mild)
	for turn: int in BOOK_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return Book.chapter_one(game)


## Chapter 1 of the book after DYING_TURNS turns of the scripted play, then one more
## turn in which the species dies out, so its closing line can be read in context. It plays
## on the old dealt paths, since a trait of trait_entries makes a species die only there.
static func dying_book_of(world_seed: int, mild: bool) -> Array[String]:
	var game := GameState.new_game_on_paths(world_seed, mild)
	for turn: int in DYING_TURNS:
		ScriptedPlay.play_turn(game)
		if game.populations.is_empty():
			return Book.chapter_one(game)
	game.trait_entries = [never_trait()]
	game.unlocked = ["never"] as Array[String]
	game.populations = {game.populations.keys()[0]: 1}
	game.end_turn()
	return Book.chapter_one(game)


## A trait that takes every stat to zero, so a species that carries it fits nowhere and
## dies: fit comes from the stats, not from a trait's requires.
static func never_trait() -> Dictionary:
	var stats := {}
	for id: String in TraitStats.ids():
		stats[id] = -TraitStats.BASE
	return {"id": "never", "name": "Never", "tier": 1, "requires": {}, "stats": stats}


## The narrator's text of each of STORY_TURNS turns of the scripted play, as
## "turn <n>: <text>", after the text new_game() tells as "turn 0", each followed by its
## spoken form, "   said: <spoken>". A turn that told several passages has a line for
## each. A turn with nothing to tell is left out.
static func turn_stories(world_seed: int, mild: bool) -> Array[String]:
	var game := GameState.new_game(world_seed, mild)
	var lines: Array[String] = []
	_add_passage(lines, 0, game.last_story)
	for turn: int in range(1, STORY_TURNS + 1):
		ScriptedPlay.play_turn(game)
		for passage: Array[Dictionary] in game.story.last_turn_passages(game):
			_add_passage(lines, turn, passage)
	return lines


static func _add_passage(lines: Array[String], turn: int, passage: Array[Dictionary]) -> void:
	var text := Narration.text_of(passage)
	if not text.is_empty():
		lines.append("turn %d: %s" % [turn, text])
		lines.append("   said: %s" % Narration.spoken_of(passage))
