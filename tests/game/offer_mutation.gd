## Puts a game on the first skip, from the game's turn on, whose end draws a mutation,
## without playing the skips: the draw depends only on the seed and the skip.
##
##   OfferMutation.offer(game)  # game.mutation.pending is a trait id now
extends RefCounted

const Mutation := preload("res://src/game/mutation.gd")
## A skip draws a mutation one time in ten, so this many skips without one means a bug.
const MOST_SKIPS := 200
## Path steps to grow at most before a group has a free answer.
const MOST_STEPS := 10
const RICH := 1000


static func offer(game: RefCounted) -> void:
	for i: int in MOST_SKIPS:
		game.turn += 1
		game.mutation.open(game)
		if game.mutation.pending != Mutation.NONE:
			return
	push_error("no mutation in %d skips" % MOST_SKIPS)


## Makes game, a new game on the three trees, wait for a mutation: its event is answered,
## and the trees grow until a group has a free answer for a mutation to give. Gives game.
static func on_three_trees(game: RefCounted) -> RefCounted:
	if game.pending_choice != game.NO_CHOICE:
		game.stay()
	grow_until_mutable(game)
	offer(game)
	return game


## Grows the trees of game, a game on the three trees, until a group has a free answer
## for a mutation to give. An event choice that waits keeps waiting.
static func grow_until_mutable(game: RefCounted) -> void:
	game.evolution_points = RICH
	for _try: int in MOST_STEPS:
		if not game.three.mutable_biomes(game).is_empty():
			break
		for open: Dictionary in game.three.open_now(game):
			if open["biome"] == "":
				game.unlock(open["id"])
				break
