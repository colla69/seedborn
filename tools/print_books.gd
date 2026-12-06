## Prints chapter 1 of the book for the seeds of the book review (issue #185): the mild
## start and the scripted play of tools/print_stories.gd.
##   ./scripts/godot.sh --headless --path . --script res://tools/print_books.gd
extends SceneTree

const PrintStories := preload("res://tools/print_stories.gd")
const Book := preload("res://src/story/book.gd")
const SEEDS: Array[int] = [5, 12, 27]


func _initialize() -> void:
	for world_seed: int in SEEDS:
		var book := PrintStories.book_of(world_seed, true)
		print("== seed %d (mild), %d words ==" % [world_seed, Book.word_count(book)])
		for paragraph: String in book:
			print(paragraph)
			print("")
	quit()
