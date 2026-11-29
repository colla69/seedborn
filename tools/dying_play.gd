## A fixed way to play badly, so the species dies out and the narrator's closing can be
## read in a played game. Each turn: move the whole of every population into its worst
## fitting neighbor, lowest id on a tie, when that fits worse than where it is; never
## unlock a trait; stay when a choice waits; then end the turn.
##
##   var game := GameState.new_game(DyingPlay.SEED, true)
##   while not game.populations.is_empty(): DyingPlay.play_turn(game)
extends RefCounted

## A mild seed whose species dies out within MAX_TURNS of this play.
const SEED := 16
const MAX_TURNS := 40


static func play_turn(game: RefCounted) -> void:
	for region_id: int in game.populations.keys():
		var worst := _worst_neighbor(game, region_id)
		if worst >= 0:
			game.move(region_id, worst)
	if game.pending_choice != game.NO_CHOICE:
		game.stay()
	game.end_turn()


static func _worst_neighbor(game: RefCounted, region_id: int) -> int:
	if not game.populations.has(region_id):
		return -1
	var worst := -1
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		if not game.can_move(region_id, neighbor) or game.fit(neighbor) >= game.fit(region_id):
			continue
		if worst < 0 or game.fit(neighbor) < game.fit(worst):
			worst = neighbor
	return worst
