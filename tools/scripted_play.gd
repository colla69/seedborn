## A fixed way to play chapter 1, the same on every run, so the story printer and the
## story tests read the same games. Each turn, as a player who both grows and evolves:
## spread from the largest population into its best fitting empty neighbor, then unlock
## the first trait of the tree that can be unlocked with the points left, on the three
## trees the first step of a tree, or the Spark, that the points pay for; answer a waiting
## choice, following the new line of a split, fleeing from an event of even index when it
## can and staying otherwise, so both answers are played, and fighting a rival met when it
## can and moving away otherwise, and on the three trees keeping a waiting mutation; then
## end the turn.
##
##   var game := GameState.new_game(42, true)
##   for turn: int in 20: ScriptedPlay.play_turn(game)
extends RefCounted


static func play_turn(game: RefCounted) -> void:
	act(game)
	game.end_turn()


## The turn's choices without ending it, for a test that ends it on a screen.
static func act(game: RefCounted) -> void:
	_spread_once(game)
	_unlock_one(game)
	_answer(game)
	if game.three != null and game.mutation.waits(game):
		game.mutation.keep(game)


## The turn's spread and answers, without evolving, for a tool that evolves by its own
## rules.
static func spread_and_answer(game: RefCounted) -> void:
	_spread_once(game)
	_answer(game)


static func _answer(game: RefCounted) -> void:
	game.split.follow_new(game)
	if not game.contact.fight(game):
		game.contact.move_away(game)
	if game.pending_choice != game.NO_CHOICE:
		if game.pending_choice % 2 == 0 and game.can_flee():
			game.flee()
		else:
			game.stay()


static func _unlock_one(game: RefCounted) -> void:
	if game.three != null:
		# Only steps and the Spark: the book notes each of them as a choice, but not every
		# answer. Answers come from the mutations it keeps.
		for offer: Dictionary in game.three.open_now(game):
			if offer["biome"] == "" and game.unlock(offer["id"]):
				return
		return
	for entry: Dictionary in game.tree:
		if game.can_unlock(entry["id"]) == "":
			game.unlock(entry["id"])
			return


static func _spread_once(game: RefCounted) -> void:
	var from := -1
	for region_id: int in game.populations:
		if from < 0 or game.populations[region_id] > game.populations[from]:
			from = region_id
	if from < 0:
		return
	var best := -1
	for neighbor: int in game.region_map.regions[from]["neighbors"]:
		if game.populations.has(neighbor) or not game.can_spread(from, neighbor):
			continue
		if best < 0 or game.fit(neighbor) > game.fit(best):
			best = neighbor
	if best >= 0:
		game.spread(from, best)
