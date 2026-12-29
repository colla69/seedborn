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


## A game dead before turn 100 gets a row in the death table; a game that lived on gets none.
func test_only_an_early_death_gets_a_row_with_its_cause() -> void:
	var death := {
		"fall": "Ice Age 99%",
		"last": "Ice Age",
		"lands": "plains 3",
		"metabolism": "rock_licker",
		"stats": "T5 H5 F5",
		"years": 60.0,
	}
	var dead := _record("metabolism", 7, 30, death)
	var lived := _record("body", 8, Balance.NEVER, {})
	var text := Balance.tables([dead, lived])
	var row := "metabolism | 7 | 30 | Ice Age 99% | Ice Age | plains 3 | rock_licker | T5 H5 F5 | 60"
	assert_true(text.contains("\n" + row), text)
	assert_true(not text.contains("body | 8 |"), text)


func _record(player: String, world_seed: int, died: int, death: Dictionary) -> Dictionary:
	return {
		"player": player,
		"seed": world_seed,
		"traits": {},
		"died": died,
		"spark": Balance.NEVER,
		"two_early": false,
		"death": death,
	}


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
