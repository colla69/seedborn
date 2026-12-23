extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const LegendPanel := preload("res://src/game/legend_panel.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TideBox := preload("res://src/ui/tide_box.gd")


## Each planet colours its biomes its own way, so a tapped hex explains its biome, not the guide.
func test_the_map_guide_has_no_biome_rows() -> void:
	var panel: Control = LegendPanel.new()
	var list := panel.find_child("LegendList", true, false)
	for row: Node in list.get_children():
		assert_true(not row.name.begins_with("Biome_"), "biome row %s" % row.name)
	panel.free()


func test_the_selected_row_shows_a_lifted_hex() -> void:
	var panel: Control = LegendPanel.new()
	var row := panel.find_child("Mark_Selected", true, false)
	assert_true(row.get_child(0).lift, "the swatch lifts")
	assert_eq(_text(row, "Line"), "The hex you tapped: it lifts off the map.")
	panel.free()


func test_the_map_guide_explains_the_shrink_mark() -> void:
	var panel: Control = LegendPanel.new()
	var row := panel.find_child("Mark_Shrinking", true, false)
	assert_true(row != null, "no Shrinking row")
	if row != null:
		assert_eq(_text(row, "Title"), "Shrinking")
		assert_eq(row.get_child(0).shrink, HexBoard.SHRINK_COLOR)
	panel.free()


## Without a game, each mark in HexBoard.MARKS has one row, the rivals one generic row.
func test_every_mark_the_board_draws_has_a_row_in_the_board_color() -> void:
	var panel: Control = LegendPanel.new()
	for mark: Dictionary in HexBoard.MARKS:
		var row := panel.find_child("Mark_" + mark["id"], true, false)
		assert_true(row != null, "no row for %s" % mark["id"])
		if row == null:
			continue
		assert_true(not _text(row, "Title").is_empty(), "%s has no title" % mark["id"])
		assert_true(not _text(row, "Line").is_empty(), "%s has no line" % mark["id"])
		for field: String in mark["swatch"]:
			var expected: Variant = mark["swatch"][field]
			if expected is Color:
				expected = HexBoard.tinted(expected)
			assert_eq(row.get_child(0).get(field), expected, mark["id"] + " " + field)
	assert_true(panel.find_child("Mark_Rival", true, false) != null, "the generic rival row")
	panel.free()


## A color the board draws a mark in, but that no mark in HexBoard.MARKS shows, is a mark
## the Map guide does not explain.
func test_every_mark_color_of_the_board_is_in_its_list_of_marks() -> void:
	var not_marks: Array[String] = [
		"BIOME_COLORS", "UNKNOWN_BIOME_COLOR", "EDGE_COLOR", "NUMBER_COLOR", "RIVAL_COLORS"
	]
	var shown: Array[Color] = []
	for mark: Dictionary in HexBoard.MARKS:
		for field: String in mark["swatch"]:
			if mark["swatch"][field] is Color:
				shown.append(mark["swatch"][field])
	var constants: Dictionary = (HexBoard as GDScript).get_script_constant_map()
	for constant: String in constants:
		if constant.ends_with("_COLOR") or constant.ends_with("_COLORS"):
			if not not_marks.has(constant):
				assert_true(shown.has(constants[constant]), "%s is in no mark" % constant)


func test_each_rival_of_the_game_has_a_row_with_its_name_in_its_color() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	var game_rivals: Array[Dictionary] = screen._game.rivals
	assert_true(not game_rivals.is_empty(), "seed 42 has rivals")
	assert_true(panel.find_child("Mark_Rival", true, false) == null, "no generic row")
	for index: int in game_rivals.size():
		var row := panel.find_child("Mark_Rival_%d" % index, true, false)
		assert_true(row != null, "no row for rival %d" % index)
		if row == null:
			continue
		assert_eq(_text(row, "Title"), game_rivals[index]["name"])
		assert_eq(row.get_child(0).circle, HexBoard.RIVAL_COLORS[index], "rival %d" % index)
		var edge := HexBoard.tinted(HexBoard.RIVAL_EDGE_COLOR)
		assert_eq(row.get_child(0).circle_edge, edge, "in the planet's background")
	screen.free()


## Kin draw in the kin color on the board and in their row, as the Kin mark shows it.
func test_a_kin_has_a_row_and_circles_in_the_kin_color() -> void:
	var game_rivals: Array[Dictionary] = [
		{"name": "Tessil", "populations": {3: 40}},
		{"name": "Tessil Fin", "populations": {5: 60}, "kin": true},
	]
	var panel: Control = LegendPanel.new()
	panel.show_rivals(game_rivals)
	var row := panel.find_child("Mark_Rival_1", true, false)
	assert_eq(_text(row, "Title"), "Tessil Fin")
	assert_eq(row.get_child(0).circle, HexBoard.KIN_COLOR)
	assert_eq(
		panel.find_child("Mark_Rival_0", true, false).get_child(0).circle, HexBoard.RIVAL_COLORS[0]
	)
	panel.free()
	assert_eq(HexBoard.rival_color(game_rivals, 1), HexBoard.KIN_COLOR)
	assert_eq(HexBoard.rival_color(game_rivals, 0), HexBoard.RIVAL_COLORS[0])


func test_the_panel_is_called_map_guide() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	assert_eq((panel.find_child("GuideTitle", true, false) as Label).text, "Map guide")
	assert_eq((screen.get_node("%LegendButton") as Control).tooltip_text, "Map guide")
	screen.free()


## The default theme's panel is half see-through, so the map and the story showed through.
func test_the_map_guide_sheet_is_dark_glass() -> void:
	var panel: Control = LegendPanel.new()
	var sheet: PanelContainer = panel.find_child("Sheet", true, false)
	var style := sheet.get_theme_stylebox("panel") as TideBox
	assert_true(style != null, "the sheet has a Tide glass background")
	if style != null:
		assert_eq(style.fill, PlanetPalette.current()["glass"])
	panel.free()


func test_the_map_guide_button_opens_the_panel_and_a_tap_on_the_panel_closes_it() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	DragInput.tap(_guide_center(screen))
	assert_true(panel.visible, "open")
	DragInput.tap(panel.get_global_rect().get_center())
	assert_true(not panel.visible, "closed by a tap on the panel")
	screen.free()


func test_a_second_tap_on_the_map_guide_button_closes_the_panel() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	DragInput.tap(_guide_center(screen))
	assert_true(panel.visible, "open")
	DragInput.tap(_guide_center(screen))
	await DragInput.lay_out()
	assert_true(not panel.visible, "closed, and not opened again")
	screen.free()


func test_a_drag_scrolls_the_map_guide_and_leaves_it_open() -> void:
	var screen := await _open_map()
	var panel: Control = screen.get_node("LegendPanel")
	DragInput.tap(_guide_center(screen))
	await DragInput.lay_out()
	var scroll: ScrollContainer = panel.find_child("LegendScroll", true, false)
	var bar := scroll.get_v_scroll_bar()
	assert_true(bar.max_value > bar.page, "the guide is longer than its scroll area")
	var start := scroll.get_global_rect().get_center()
	await DragInput.drag(start, start - Vector2(0, 100))
	assert_true(panel.visible, "still open")
	assert_true(scroll.scroll_vertical > 0, "scrolled")
	screen.free()


func _open_map() -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(GameState.new_game(42, true))
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	# Seed 42 opens on a choice, whose popup takes every tap until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	await DragInput.lay_out()
	return screen


static func _guide_center(screen: Control) -> Vector2:
	return (screen.get_node("%LegendButton") as Control).get_global_rect().get_center()


static func _text(row: Node, label: String) -> String:
	return (row.find_child(label, true, false) as Label).text
