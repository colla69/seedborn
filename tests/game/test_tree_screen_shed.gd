## The Shed button on the sheet of a trait the species holds.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")


func test_shedding_from_the_screen_sheds_the_trait() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var id := _first_tier_one(game)
	game.evolution_points = 50
	game.unlock(id)
	var screen := _open_screen(game)
	_tap(screen, game.tree[0]["id"])
	var shed_button: Button = screen.get_node("%ShedButton")
	assert_true(not shed_button.visible, "the seed of life has no Shed")
	_tap(screen, id)
	assert_true(shed_button.visible and not shed_button.disabled, "held, nothing on it")
	assert_eq(shed_button.text, "Shed: +%d EP back" % floori(int(game.paid[id]) / 2.0))
	shed_button.pressed.emit()
	assert_true(not game.unlocked.has(id), id)
	assert_true(not shed_button.visible, "shed once")
	assert_true(screen.get_node("%UnlockButton").visible, "it can be evolved again")
	screen.free()


func test_the_shed_button_of_a_trait_not_paid_for_names_no_points() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var id := _first_tier_one(game)
	game.unlocked.append(id)
	var screen := _open_screen(game)
	_tap(screen, id)
	var shed_button: Button = screen.get_node("%ShedButton")
	assert_true(shed_button.visible and not shed_button.disabled, "held, nothing on it")
	assert_eq(shed_button.text, "Shed")
	screen.free()


func test_the_shed_button_of_a_trait_a_held_child_builds_on_says_why() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var tier_two := func(entry: Dictionary) -> bool: return int(entry["tier"]) == 2
	var child: Dictionary = game.tree.filter(tier_two)[0]
	var parent: String = child["after"][0]
	game.unlocked.append_array([parent, child["id"]] as Array[String])
	var screen := _open_screen(game)
	_tap(screen, parent)
	var shed_button: Button = screen.get_node("%ShedButton")
	assert_true(shed_button.visible and shed_button.disabled, "held but kept")
	assert_eq(shed_button.text, "%s builds on it" % child["name"])
	screen.free()


func _first_tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1:
			return entry["id"]
	return ""


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
