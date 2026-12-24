extends "res://tests/test_case.gd"

const Balance := preload("res://tools/three_tree_balance.gd")


## The full measurement runs by hand; this plays 2 seeds for 20 turns so the tool keeps
## working, and each player grows its own tree first.
func test_two_seeds_for_twenty_turns_print_every_table() -> void:
	var text := Balance.measure(1, 2, 20)
	for title: String in ["path trait", "path", "answer", "player", "stat"]:
		assert_true(text.contains("\n" + title + " "), "no table of %s" % title)
	for player: String in Balance.PLAYERS:
		assert_true(text.contains("\n" + player + " "), "no row of %s" % player)
	var game := Balance.play(1, "senses", 20)
	assert_true(game["traits"].has(_first_senses_step(game)), str(game["traits"]))


func _first_senses_step(game: Dictionary) -> String:
	for id: String in game["traits"]:
		if Balance.ThreeTrees.trait_by_id(id).get("tree", "") == "senses":
			return id
	return "a step of the senses tree"
