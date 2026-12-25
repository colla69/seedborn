## Everything that opens over the map closes with the same X: no text, the tooltip "Close",
## a thumb's size but no wider, and last in its row, at the top right.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MainScene := preload("res://src/main.tscn")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/three_tree_screen.tscn")
const GlobePreviewScene := preload("res://src/render/globe_preview.tscn")

const MAX_WIDTH := 100.0


func test_the_skill_tree_closes_with_the_x() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	_assert_is_the_x(Phone.screen_of(phone).get_node("%BackButton"), "tree")
	phone.free()


func test_a_trait_card_closes_with_the_x() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	screen.pill(_open_choice(game, "body")).pressed.emit()
	await Phone.lay_out()
	_assert_is_the_x(screen.get_node("%CloseButton"), "trait card")
	phone.free()


func test_the_globe_page_closes_with_the_x() -> void:
	var phone := Phone.open(GlobePreviewScene, func(s: Control) -> void: s.start_with(42, false))
	await Phone.lay_out()
	_assert_is_the_x(Phone.screen_of(phone).get_node("%BackButton"), "globe")
	phone.free()


func test_the_debug_screen_closes_with_the_x() -> void:
	var phone := Phone.open(MainScene, func(s: Control) -> void: s.start_with(5, true))
	await Phone.lay_out()
	_assert_is_the_x(Phone.screen_of(phone).get_node("%BackButton"), "debug")
	phone.free()


func test_a_panel_closes_with_the_x() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%HistoryButton").pressed.emit()
	await Phone.lay_out()
	var panel: Control = screen.get_node("HistoryPanel")
	_assert_is_the_x(panel.find_child("HistoryCloseButton", true, false), "History")
	phone.free()


func _open_choice(game: RefCounted, tree_id: String) -> String:
	for choice: Dictionary in game.three.growth.choices(tree_id):
		if choice["open"]:
			return choice["id"]
	return ""


func _assert_is_the_x(button: Button, where: String) -> void:
	assert_true(button.is_visible_in_tree(), "%s: the X shows" % where)
	assert_eq(button.text, "", "%s: no text" % where)
	assert_true(button.icon != null, "%s: an icon" % where)
	assert_eq(button.tooltip_text, "Close", where)
	assert_true(
		button.size.x >= Phone.MIN_TAP_HEIGHT and button.size.y >= Phone.MIN_TAP_HEIGHT,
		"%s: %s is a thumb's size" % [where, button.size]
	)
	assert_true(button.size.x <= MAX_WIDTH, "%s: %d px wide" % [where, button.size.x])
	var right := button.get_global_rect().end.x
	for sibling: Node in button.get_parent().get_children():
		var other := sibling as Control
		if other == null or other == button or not other.visible:
			continue
		assert_true(
			other.get_global_rect().end.x < right,
			"%s: %s ends right of the X" % [where, other.name]
		)
