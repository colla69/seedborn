## The cost of a trait on its card: only in the Evolve button's gem, never in the needs.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const TraitCard := preload("res://src/game/trait_card.gd")


func test_a_trait_the_points_do_not_cover_draws_its_cost_in_red() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.evolution_points = 0
	var id := _first_locked_tier_one(game)
	var screen := _open_screen(game)
	_tap(screen, id)
	var needs := _needs(screen)
	assert_true(not needs.contains("Costs"), "the gem shows the cost: %s" % needs)
	var button: Button = screen.get_node("%UnlockButton")
	assert_true(button.visible, "the Evolve button shows the cost")
	assert_true(button.disabled, "no points, greyed out")
	var card: Control = screen.get_node("%SheetColumn")
	assert_eq(card.shown_cost(), game.cost(id))
	assert_eq(card.shown_cost_color(), TraitCard.FALL_COLOR, "the points fall short")
	screen.free()


func test_a_trait_that_can_be_evolved_shows_its_cost_only_in_the_gem() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.evolution_points = 50
	var id := _first_locked_tier_one(game)
	var screen := _open_screen(game)
	_tap(screen, id)
	var needs := _needs(screen)
	assert_true(not needs.contains("Costs"), needs)
	var button: Button = screen.get_node("%UnlockButton")
	assert_true(button.visible and not button.disabled, "can evolve")
	var card: Control = screen.get_node("%SheetColumn")
	assert_eq(card.shown_cost(), game.cost(id))
	assert_eq(card.shown_cost_color(), TraitCard.COST_TEXT_COLOR)
	screen.free()


func test_a_trait_with_a_missing_need_shows_the_button_greyed_out_with_its_cost() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var child := _entry("child", 2, [])
	child["after"] = ["other"]
	game.tree = [_entry("root", 1, []), _entry("other", 1, []), child]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	game.evolution_points = 50
	var screen := _open_screen(game)
	_tap(screen, "child")
	assert_true(_needs(screen).contains("× After one of: Other"), _needs(screen))
	var button: Button = screen.get_node("%UnlockButton")
	assert_true(button.visible, "shows the cost")
	assert_true(button.disabled, "a need is missing")
	var card: Control = screen.get_node("%SheetColumn")
	assert_eq(card.shown_cost(), game.cost("child"))
	assert_eq(card.shown_cost_color(), TraitCard.COST_TEXT_COLOR, "the points cover it")
	screen.free()


func test_an_unlocked_or_closed_trait_shows_no_evolve_button() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.tree = [_entry("root", 1, []), _entry("rival_a", 2, ["rival_b"])]
	game.tree.append(_entry("rival_b", 2, ["rival_a"]))
	game.unlocked = ["root", "rival_a"] as Array[String]
	game.starting_count = 2
	game.evolution_points = 50
	var screen := _open_screen(game)
	for id: String in ["root", "rival_a", "rival_b"]:
		_tap(screen, id)
		assert_true(not screen.get_node("%UnlockButton").visible, id)
	screen.free()


func test_a_trait_with_no_need_left_but_the_cost_hides_the_empty_needs() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.tree = [_entry("root", 1, []), _entry("plain", 1, [])]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	var screen := _open_screen(game)
	_tap(screen, "plain")
	var needs := screen.get_node("%Body/Needs") as RichTextLabel
	assert_true(not needs.visible, "no gap for an empty list: '%s'" % needs.text)
	screen.free()


func _entry(id: String, tier: int, excludes: Array) -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"kind": "body",
		"description": "",
		"tier": tier,
		"after": [] if tier == 1 else ["root"],
		"excludes": excludes,
		"requires": {},
	}


func _first_locked_tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and not game.unlocked.has(entry["id"]):
			return entry["id"]
	return ""


## The needs on the card as BBCode, with the condition icons.
func _needs(screen: Control) -> String:
	return (screen.get_node("%Body/Needs") as RichTextLabel).text


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
