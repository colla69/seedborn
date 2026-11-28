## Prints the stories of a fixed list of seeds, for the review's story check.
## Run it with ./scripts/stories.sh.
extends SceneTree

const Story := preload("res://src/evolution/story.gd")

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
	quit()


func _print_all(seeds: Array[int], mild: bool) -> void:
	for world_seed in seeds:
		print("== seed %d (%s) ==" % [world_seed, "mild" if mild else "wild"])
		for line in Story.tell(world_seed, mild):
			print(line)
		print("-- tree --")
		for line in Story.tell_tree(world_seed, mild):
			print(line)
