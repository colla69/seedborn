## The skill tree as a phone shows it, beyond the fit checks in test_phone_screens.gd,
## which is at its limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")

const SEEDS := 6


func test_the_tree_screen_shows_the_seed_of_life_as_its_root_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var label := "seed %d" % seed_value
		var canvas: Control = screen.get_node("%Canvas")
		var root: Button = canvas.get_node("seed_of_life")
		var scroll: Control = screen.get_node("%Scroll")
		assert_true(
			scroll.get_global_rect().encloses(root.get_global_rect()), "%s: root in view" % label
		)
		for entry: Dictionary in game.tree:
			var other: Button = canvas.get_node(NodePath(entry["id"]))
			assert_true(
				other.position.x >= root.position.x,
				"%s: %s left of the root" % [label, entry["id"]]
			)
			assert_true(
				other.position.y >= root.position.y, "%s: %s above the root" % [label, entry["id"]]
			)
		phone.free()


## The Shed button of a held trait says why it stays: the held child with the longest name
## builds on it.
func test_the_tree_sheet_of_a_held_trait_with_its_shed_reason_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var child := _longest_named_child(game)
		var parent: String = child["after"][0]
		game.unlocked.append_array([parent, child["id"]] as Array[String])
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		(screen.get_node("%Canvas").get_node(NodePath(parent)) as Button).pressed.emit()
		await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
		await Phone.lay_out()
		var found := Phone.problems(phone)
		# The first few are enough to see what is wrong.
		assert_true(found.is_empty(), "seed %d: %s" % [seed_value, "; ".join(found.slice(0, 3))])
		phone.free()


static func _longest_named_child(game: RefCounted) -> Dictionary:
	var longest := {}
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) < 2:
			continue
		if longest.is_empty() or entry["name"].length() > longest["name"].length():
			longest = entry
	return longest
