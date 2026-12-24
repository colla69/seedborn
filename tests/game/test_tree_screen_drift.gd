## The mark and the sheet line of a trait the story said is fading by drift.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const TraitDrift := preload("res://src/game/trait_drift.gd")


func test_a_fading_trait_has_the_drift_mark_and_says_when_it_is_lost() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var id := _first_tier_one(game)
	game.evolution_points = 50
	game.unlock(id)
	game.drift.trait_id = id
	game.drift.skips = TraitDrift.DRIFT_WARN_SKIPS - 1
	var screen := _open_screen(game)
	var mark: Control = screen.get_node("%Canvas").get_node(NodePath(id)).get_node("Drift")
	assert_true(not mark.visible, "not announced yet")
	screen.free()
	game.drift.skips = TraitDrift.DRIFT_WARN_SKIPS
	screen = _open_screen(game)
	mark = screen.get_node("%Canvas").get_node(NodePath(id)).get_node("Drift")
	assert_true(mark.visible, "announced")
	(screen.get_node("%Canvas").get_node(NodePath(id)) as Button).pressed.emit()
	var details: String = screen.get_node("%SheetColumn").all_text()
	var skips_left := TraitDrift.DRIFT_SKIPS - TraitDrift.DRIFT_WARN_SKIPS
	assert_true(details.contains("Fading: lost in %d skips" % skips_left), details)
	screen.free()


func _first_tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and game.can_unlock(entry["id"]) == "":
			return entry["id"]
	return ""


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
