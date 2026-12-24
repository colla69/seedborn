extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const TreeCard := preload("res://src/game/tree_card.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const WideWindow := preload("res://tests/game/wide_window.gd")
const TideBox := preload("res://src/ui/tide_box.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TierTabs := preload("res://src/game/tier_tabs.gd")


func test_a_refresh_with_no_change_in_the_game_restyles_no_card() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var screen := _open_screen(game)
	var before := _restyles(screen)
	screen.show_changes(GameClock.years_kept_on(game))
	assert_eq(_restyled(screen, before), [] as Array[String])
	screen.free()


func test_a_tap_restyles_only_the_tapped_cards() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var screen := _open_screen(game)
	var ids := _tier_one(game)
	var before := _restyles(screen)
	_tap(screen, ids[0])
	assert_eq(_restyled(screen, before), [ids[0]] as Array[String], "the dimmed cards too")
	var foam: Color = PlanetPalette.current()["foam"]
	assert_eq(_border(screen, ids[0]), TreeScreen.SELECTED_BORDER)
	assert_eq(_line(screen, ids[0]), foam, "a picked card has the foam line")
	before = _restyles(screen)
	_tap(screen, ids[1])
	var both: Array[String] = [ids[0], ids[1]]
	both.sort()
	assert_eq(_restyled(screen, before), both)
	assert_eq(_border(screen, ids[1]), TreeScreen.SELECTED_BORDER)
	assert_eq(_line(screen, ids[1]), foam, "a picked card has the foam line")
	var look: Dictionary = screen.look_of(_entry(game, ids[0]), game.node_state(ids[0]))
	var outline: int = look["outline_width"]
	assert_eq(_border(screen, ids[0]), outline, "the look's own outline again")
	assert_eq(_line(screen, ids[0]), TierTabs.DOT_COLOR, "the gold line of an affordable card")
	screen.free()


func test_an_unlock_shows_the_new_looks_as_a_fresh_screen_does() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.evolution_points = 50
	var screen := _open_screen(game)
	var id := _tier_one(game)[0]
	_tap(screen, id)
	var states_before := _states(game)
	screen.get_node("%UnlockButton").pressed.emit()
	assert_eq(game.node_state(id), GameState.NodeState.UNLOCKED)
	var changed := 0
	for other: String in states_before:
		if other != id and states_before[other] != game.node_state(other):
			changed += 1
	assert_true(changed > 0, "the unlock opened or closed no other trait")
	var fresh := _open_screen(game)
	_tap(fresh, id)
	for entry: Dictionary in game.tree:
		var card_id: String = entry["id"]
		assert_eq(_looks(screen, card_id), _looks(fresh, card_id), card_id)
	fresh.free()
	screen.free()


func _tier_one(game: RefCounted) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in game.tree:
		var can: bool = game.node_state(entry["id"]) == GameState.NodeState.CAN_UNLOCK
		if int(entry["tier"]) == 1 and can:
			ids.append(entry["id"])
	ids.sort()
	return ids


func _states(game: RefCounted) -> Dictionary:
	var states := {}
	for entry: Dictionary in game.tree:
		states[entry["id"]] = game.node_state(entry["id"])
	return states


## What a card shows that a refresh can change.
func _looks(screen: Control, id: String) -> Array:
	var card := _card(screen, id)
	var style := card.get_theme_stylebox("normal") as TideBox
	return [
		style.fill,
		style.line_width,
		style.line,
		style.radius,
		card.get_theme_color("font_color"),
		card.medallion_color(),
		card.shown_top(),
		card.tie_texts(),
		(card.get_node("Ground") as Control).visible,
		(card.get_node("Drift") as Control).visible,
		(card.get_node("Strike") as Control).visible,
		card.modulate,
	]


func _entry(game: RefCounted, id: String) -> Dictionary:
	for entry: Dictionary in game.tree:
		if entry["id"] == id:
			return entry
	return {}


func _border(screen: Control, id: String) -> int:
	return (_card(screen, id).get_theme_stylebox("normal") as TideBox).line_width


func _line(screen: Control, id: String) -> Color:
	return (_card(screen, id).get_theme_stylebox("normal") as TideBox).line


func _restyles(screen: Control) -> Dictionary:
	var counts := {}
	for card: Node in screen.get_node("%Canvas").get_children():
		if card is TreeCard:
			counts[String(card.name)] = (card as TreeCard).restyles
	return counts


## The cards restyled since the counts, sorted by id.
func _restyled(screen: Control, before: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for id: String in before:
		if _card(screen, id).restyles != before[id]:
			ids.append(id)
	ids.sort()
	return ids


func _card(screen: Control, id: String) -> TreeCard:
	return screen.get_node("%Canvas").get_node(NodePath(id)) as TreeCard


func _tap(screen: Control, trait_id: String) -> void:
	_card(screen, trait_id).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	return WideWindow.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
