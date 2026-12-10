## Puts a game on the first skip, from the game's turn on, whose end draws a mutation,
## without playing the skips: the draw depends only on the seed and the skip.
##
##   OfferMutation.offer(game)  # game.mutation.pending is a trait id now
extends RefCounted

const Mutation := preload("res://src/game/mutation.gd")
## A skip draws a mutation one time in ten, so this many skips without one means a bug.
const MOST_SKIPS := 200


static func offer(game: RefCounted) -> void:
	for i: int in MOST_SKIPS:
		game.turn += 1
		game.mutation.open(game)
		if game.mutation.pending != Mutation.NONE:
			return
	push_error("no mutation in %d skips" % MOST_SKIPS)
