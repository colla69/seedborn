extends "res://tests/test_case.gd"

const Balance := preload("res://tools/three_tree_balance.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")

const FIRST_COLUMN := {"player": "spark", "trait": "held"}


## The full measurement runs by hand; this plays 2 seeds for 20 turns so the tool keeps
## working, on the part trees, and the body player grows its own tree first.
func test_two_seeds_for_twenty_turns_print_every_table() -> void:
	var text := Balance.measure(1, 2, 20)
	for title: String in FIRST_COLUMN:
		var header := Balance._row([title, FIRST_COLUMN[title]])
		assert_true(text.contains("\n" + header), "no table of %s" % title)
	for player: String in Balance.PLAYERS:
		assert_true(_has_player_row(text, player), "no row of %s" % player)
	var game := Balance.play(1, "body", 20)
	assert_true(_holds_body_trait(game), str(game["traits"]))


## A player row ends with the games that could pay for two traits early, out of 2.
func _has_player_row(text: String, player: String) -> bool:
	for line: String in text.split("\n"):
		if line.begins_with(player.rpad(22)) and line.ends_with("/2"):
			return true
	return false


func _holds_body_trait(game: Dictionary) -> bool:
	for id: String in game["traits"]:
		if PartTraits.trait_by_id(id).get("tree", "") == "body":
			return true
	return false
