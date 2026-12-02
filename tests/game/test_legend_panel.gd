extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const LegendPanel := preload("res://src/game/legend_panel.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")

const MARKS: Array[String] = [
	"Lit", "Selected", "Warning", "Struck", "Closed", "Population", "Predators"
]


## A biome added to the board later fails here until the key names and explains it.
func test_every_biome_on_the_board_has_a_named_and_explained_row_in_its_color() -> void:
	var panel: Control = LegendPanel.new()
	for biome_id: String in HexBoard.BIOME_COLORS:
		var row := panel.find_child("Biome_" + biome_id, true, false)
		assert_true(row != null, "no row for %s" % biome_id)
		if row == null:
			continue
		assert_true(not _text(row, "Title").is_empty(), "%s has no name" % biome_id)
		assert_true(not _text(row, "Line").is_empty(), "%s has no line" % biome_id)
		assert_eq(row.get_child(0).ground, HexBoard.BIOME_COLORS[biome_id], biome_id)
	panel.free()


func test_the_shallows_are_called_shallows() -> void:
	var panel: Control = LegendPanel.new()
	var row := panel.find_child("Biome_shallows", true, false)
	assert_eq(_text(row, "Title"), "Shallows")
	assert_eq(_text(row, "Line"), "Shallow water along the coast.")
	panel.free()


func test_every_mark_the_board_draws_has_a_row_in_the_board_color() -> void:
	var panel: Control = LegendPanel.new()
	for mark: String in MARKS:
		var row := panel.find_child("Mark_" + mark, true, false)
		assert_true(row != null, "no row for %s" % mark)
		if row != null:
			assert_true(not _text(row, "Line").is_empty(), mark)
	var swatch := func(mark: String) -> Control:
		return panel.find_child("Mark_" + mark, true, false).get_child(0)
	assert_eq(swatch.call("Lit").outline, HexBoard.LIT_COLOR)
	assert_eq(swatch.call("Selected").outline, HexBoard.SELECTED_COLOR)
	assert_eq(swatch.call("Warning").inset, HexBoard.WARNING_COLOR)
	assert_eq(swatch.call("Struck").tint, HexBoard.STRUCK_COLOR)
	assert_eq(swatch.call("Closed").tint, HexBoard.CLOSED_COLOR)
	assert_true(swatch.call("Population").population)
	assert_eq(swatch.call("Predators").badge, HexBoard.PREDATOR_COLOR)
	panel.free()


func test_the_key_button_opens_the_panel_and_a_tap_on_the_panel_closes_it() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	DragInput.tap(_key_center(screen))
	assert_true(panel.visible, "open")
	DragInput.tap(panel.get_global_rect().get_center())
	assert_true(not panel.visible, "closed by a tap on the panel")
	screen.free()


func test_a_second_tap_on_the_key_button_closes_the_panel() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	DragInput.tap(_key_center(screen))
	assert_true(panel.visible, "open")
	DragInput.tap(_key_center(screen))
	await DragInput.lay_out()
	assert_true(not panel.visible, "closed, and not opened again")
	screen.free()


func test_a_drag_scrolls_the_key_and_leaves_it_open() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	DragInput.tap(_key_center(screen))
	await DragInput.lay_out()
	var scroll: ScrollContainer = panel.find_child("LegendScroll", true, false)
	var bar := scroll.get_v_scroll_bar()
	assert_true(bar.max_value > bar.page, "the key is longer than its scroll area")
	var start := scroll.get_global_rect().get_center()
	await DragInput.drag(start, start - Vector2(0, 100))
	assert_true(panel.visible, "still open")
	assert_true(scroll.scroll_vertical > 0, "scrolled")
	screen.free()


func _open_map() -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(GameState.new_game(42, true))
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	await DragInput.lay_out()
	return screen


static func _key_center(screen: Control) -> Vector2:
	return (screen.get_node("%LegendButton") as Control).get_global_rect().get_center()


static func _text(row: Node, label: String) -> String:
	return (row.find_child(label, true, false) as Label).text
