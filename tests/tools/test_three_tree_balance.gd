extends "res://tests/test_case.gd"

const Balance := preload("res://tools/three_tree_balance.gd")

const FIRST_COLUMN := {
	"path trait": "held", "path": "held", "answer": "held", "player": "step 2", "stat": "up"
}


## The full measurement runs by hand; this plays 2 seeds for 20 turns so the tool keeps
## working, and each player grows its own tree first.
func test_two_seeds_for_twenty_turns_print_every_table() -> void:
	var text := Balance.measure(1, 2, 20)
	for title: String in FIRST_COLUMN:
		var header := Balance._row([title, FIRST_COLUMN[title]])
		assert_true(text.contains("\n" + header), "no table of %s" % title)
	for player: String in Balance.PLAYERS:
		assert_true(_has_player_row(text, player), "no row of %s" % player)
	var game := Balance.play(1, "senses", 20)
	assert_true(_holds_senses_step(game), str(game["traits"]))


## A player row ends with the games that died before turn 100, out of 2; the stat table
## has a row named senses too, so the name alone does not tell them apart.
func _has_player_row(text: String, player: String) -> bool:
	for line: String in text.split("\n"):
		if line.begins_with(player.rpad(22)) and line.ends_with("/2"):
			return true
	return false


## Answers carry a tree too, so only a trait with a step counts.
func _holds_senses_step(game: Dictionary) -> bool:
	for id: String in game["traits"]:
		var found: Dictionary = Balance.ThreeTrees.trait_by_id(id)
		if found.has("step") and found.get("tree", "") == "senses":
			return true
	return false
