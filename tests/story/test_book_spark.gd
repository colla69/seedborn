## The book of a species that evolved the Spark of Mind: the Spark in a sentence of its
## own, then a closing line that says they woke.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Book := preload("res://src/story/book.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Narration := preload("res://src/story/narration.gd")


func test_the_spark_is_told_alone_and_the_book_closes_on_a_species_that_woke() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(27, true, false)
	_ready_for_the_spark(game)
	var plain := _plain_unlock_now(game)
	assert_true(plain != "", "seed 27 can grow a trait the book tells without a reason")
	assert_true(game.unlock(TraitCatalog.SPARK_ID), "the Spark unlocks")
	var told: Array[Dictionary] = Book.sentences(game)
	var spark_lines := told.filter(
		func(sentence: Dictionary) -> bool:
			return (sentence["text"] as String).contains(TraitCatalog.SPARK_NAME)
	)
	assert_eq(spark_lines.size(), 1, str(told))
	var spark_text: String = spark_lines[0]["text"]
	assert_true(not spark_text.contains(plain), spark_text)
	var woke: Array = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))[Book.WOKE]
	assert_eq(told[-1]["kind"], Book.CLOSING)
	assert_true(woke.has(told[-1]["text"]), told[-1]["text"])


func test_a_species_without_the_spark_gets_no_closing_line() -> void:
	var game := GameState.new_game(27, true)
	assert_true(not game.chapter_done(), "chapter 1 goes on")
	var told: Array[Dictionary] = Book.sentences(game)
	assert_true(
		told.all(func(sentence: Dictionary) -> bool: return sentence["kind"] != Book.CLOSING)
	)


## Holds a tier 5 trait and two sense traits of tier 3 or higher, without telling them, and
## points for the Spark and one more trait.
static func _ready_for_the_spark(game: RefCounted) -> void:
	var top: Array = game.tree.filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == TraitCatalog.SPARK_TIER - 1
	)
	var senses: Array = game.tree.filter(
		func(entry: Dictionary) -> bool:
			var tier := int(entry["tier"])
			return entry["kind"] == "sense" and tier >= 3 and tier < TraitCatalog.SPARK_TIER
	)
	game.unlocked.append_array([top[0]["id"], senses[0]["id"], senses[1]["id"]])
	game.evolution_points = 1000


## Unlocks the first trait the book would tell in a plain list, and returns its name, or ""
## when none can be unlocked.
static func _plain_unlock_now(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if entry["id"] == TraitCatalog.SPARK_ID or game.can_unlock(entry["id"]) != "":
			continue
		game.unlock(entry["id"])
		var index: int = game.narration.record.size() - 1
		while game.narration.record[index]["kind"] != Narration.RECORD_CHOICE:
			index -= 1
		if Book._plan(game.narration)["plain"].has(index):
			return entry["name"]
	return ""
