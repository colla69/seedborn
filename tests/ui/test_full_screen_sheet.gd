## The panels of the map screen as glass popups: where they lie, how they look, and that a
## tap on the dim beside one closes it.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/three_tree_screen.tscn")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TideBox := preload("res://src/ui/tide_box.gd")

## Each panel of the map screen, and the button that opens it.
const PANEL_BUTTONS := {
	"HistoryPanel": "%HistoryButton",
	"SpeciesSheet": "%TopBar",
	"VoicePanel": "%VoiceButton",
	"LegendPanel": "%LegendButton",
	"IntroPanel": "%IntroButton",
}
## A tap on the dim ends the intro, which marks it as seen in this file.
const SETTINGS_PATH := "user://test_full_screen_sheet_settings.cfg"


## While a panel is open, a popup of dark glass lies below the top bar, a gap away from the
## screen's edges, over a dim of the whole screen, the bar included. The Voice slider has a
## visible track across the popup's width, and its switch is as large as a button.
func test_every_panel_is_a_glass_popup_below_the_bar() -> void:
	var gap := FullScreenSheet.GAP
	for panel_name: String in PANEL_BUTTONS:
		var phone := await _open_panel(panel_name)
		var screen := Phone.screen_of(phone)
		var panel: Control = screen.get_node(panel_name)
		assert_eq(panel.modulate.a, 1.0, "%s has faded in" % panel_name)
		var sheet: Control = panel.get_node("Sheet")
		assert_true(sheet.is_visible_in_tree(), panel_name)
		var top := roundi((screen.get_node("%ValuesPanel") as Control).get_global_rect().end.y)
		var area := sheet.get_global_rect()
		assert_eq(
			Rect2i(area.position.round(), area.size.round()),
			Rect2i(gap, top + gap, Phone.SIZE.x - 2 * gap, Phone.SIZE.y - top - 2 * gap),
			panel_name
		)
		var dim := panel.get_node("Dim") as ColorRect
		assert_eq(dim.color, FullScreenSheet.DIM, panel_name)
		_assert_dims_the_whole_screen(dim, panel_name)
		var style := sheet.get_theme_stylebox("panel") as TideBox
		assert_true(style != null, "%s has a Tide glass panel" % panel_name)
		if style != null:
			assert_eq(style.fill, PlanetPalette.current()["glass"], panel_name)
			assert_eq(style.radius, PlanetPalette.PANEL_RADIUS, panel_name)
			assert_eq(style.line, PlanetPalette.current()["foam"], panel_name)
		if panel_name == "VoicePanel":
			_assert_the_voice_controls_are_easy_to_see(sheet)
		phone.free()
	DirAccess.remove_absolute(SETTINGS_PATH)


## The tree's Species sheet starts a gap below its bar, over a dim of the whole screen.
func test_the_species_sheet_on_the_tree_dims_the_whole_screen() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%TopBar").stats_pressed.emit()
	await Phone.lay_out()
	var panel: Control = screen.get_node("SpeciesSheet")
	var top := roundi((screen.get_node("%TopBar") as Control).get_global_rect().end.y)
	var sheet := (panel.get_node("Sheet") as Control).get_global_rect()
	assert_eq(roundi(sheet.position.y), top + FullScreenSheet.GAP, "a gap below the bar")
	_assert_dims_the_whole_screen(panel.get_node("Dim"), "the tree's Species sheet")
	phone.free()


## The headless window is 1280 px wide: the popup keeps to a phone's width in its middle.
func test_a_panel_on_a_wide_window_is_at_most_720_px_wide_and_centred() -> void:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(GameState.new_game(42, true))
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	await Phone.lay_out()
	assert_true(screen.size.x > FullScreenSheet.MAX_WIDTH + 2 * FullScreenSheet.GAP, "wide")
	screen.get_node("%HistoryButton").pressed.emit()
	await Phone.lay_out()
	var area := (screen.get_node("HistoryPanel/Sheet") as Control).get_global_rect()
	assert_eq(roundi(area.size.x), FullScreenSheet.MAX_WIDTH)
	assert_eq(roundi(area.get_center().x), roundi(screen.get_global_rect().get_center().x))
	screen.free()


## A tap on the dim beside the popup closes the panel, as Close does.
func test_a_tap_on_the_dim_closes_the_panel() -> void:
	for panel_name: String in PANEL_BUTTONS:
		var phone := await _open_panel(panel_name)
		var screen := Phone.screen_of(phone)
		var panel: Control = screen.get_node(panel_name)
		assert_true(panel.visible, "%s opens" % panel_name)
		var sheet := (panel.get_node("Sheet") as Control).get_global_rect()
		var beside := Vector2(FullScreenSheet.GAP / 2.0, sheet.end.y + FullScreenSheet.GAP / 2.0)
		phone.push_input(_click(beside, true))
		phone.push_input(_click(beside, false))
		assert_true(not panel.visible, "%s closes on a tap on the dim" % panel_name)
		phone.free()
	DirAccess.remove_absolute(SETTINGS_PATH)


## A swipe that starts beside the popup scrolls, so it must not close the panel.
func test_a_drag_on_the_dim_keeps_the_panel_open() -> void:
	var phone := await _open_panel("HistoryPanel")
	var panel: Control = Phone.screen_of(phone).get_node("HistoryPanel")
	var sheet := (panel.get_node("Sheet") as Control).get_global_rect()
	var start := Vector2(FullScreenSheet.GAP / 2.0, sheet.end.y + FullScreenSheet.GAP / 2.0)
	phone.push_input(_click(start, true))
	phone.push_input(_click(start + Vector2(0, -DragScroll.DRAG_THRESHOLD * 3), false))
	assert_true(panel.visible, "a drag on the dim keeps the panel open")
	phone.free()


## The map screen on a phone, with the panel open and faded in. Free the returned viewport.
func _open_panel(panel_name: String) -> SubViewport:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(
		MapScreenScene,
		func(screen: Control) -> void:
			screen.intro_settings_path = SETTINGS_PATH
			screen.start_with(game)
	)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	# Seed 42 opens on a choice, whose popup takes every tap until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	var opener: Control = screen.get_node(PANEL_BUTTONS[panel_name])
	if opener.has_signal("stats_pressed"):
		opener.emit_signal("stats_pressed")
	else:
		(opener as Button).pressed.emit()
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	return phone


static func _click(at: Vector2, pressed: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = pressed
	return click


func _assert_dims_the_whole_screen(dim: Control, panel_name: String) -> void:
	var dimmed := dim.get_global_rect()
	assert_eq(
		Rect2i(dimmed.position.round(), dimmed.size.round()),
		Rect2i(Vector2i.ZERO, Phone.SIZE),
		"%s dims the whole screen" % panel_name
	)


func _assert_the_voice_controls_are_easy_to_see(sheet: Control) -> void:
	var slider := sheet.find_child("SpeedSlider", true, false) as HSlider
	var track := slider.get_theme_stylebox("slider") as StyleBoxFlat
	assert_true(track != null and track.get_minimum_size().y >= 8, "a visible track")
	assert_true(track.bg_color.a == 1.0, "an opaque track")
	assert_true(slider.size.x >= sheet.size.x * 0.85, "the slider is %d px wide" % slider.size.x)
	var toggle := sheet.find_child("VoiceToggle", true, false) as Control
	var close := sheet.find_child("CloseButton", true, false) as Control
	assert_true(toggle.size.x >= close.size.x and toggle.size.y >= close.size.y, "the switch")
