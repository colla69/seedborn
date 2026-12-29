## The top bar of the map and the tree screens: one scene with the year, the points and
## survival after their icons. A tap on the values opens and closes the Species sheet. Every
## cover's sheet opens below the bar, and its dim lies over the bar, so a tap there only
## closes the cover.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/part_tree_screen.tscn")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const TOP_BAR_SCENE := "res://src/ui/top_bar.tscn"
## The value label → its icon.
const VALUE_ICONS := {
	"Turn": "res://assets/icons/year.svg",
	"Points": "res://assets/icons/points.svg",
	"Survival": "res://assets/icons/survival.svg",
}
## Each cover of the map screen → the control that opens it.
const MAP_COVERS := {
	"HistoryPanel": "%HistoryButton",
	"SpeciesSheet": "%TopBar",
	"VoicePanel": "%VoiceButton",
	"LegendPanel": "%LegendButton",
	"IntroPanel": "%IntroButton",
	"%BurgerMenu": "%BurgerButton",
}


func test_the_map_and_the_tree_use_the_same_bar() -> void:
	for scene: PackedScene in [MapScreenScene, TreeScreenScene]:
		var phone := _open(scene)
		var bar: Control = Phone.screen_of(phone).get_node("%TopBar")
		assert_eq(bar.scene_file_path, TOP_BAR_SCENE, scene.resource_path)
		phone.free()


func test_each_value_shows_its_icon_before_it() -> void:
	var phone := _open(MapScreenScene)
	var bar: Control = Phone.screen_of(phone).get_node("%TopBar")
	for value: String in VALUE_ICONS:
		var label: Control = bar.get_node("%" + value)
		var icon := label.get_parent().get_child(0) as TextureRect
		assert_true(icon != null, "%s has an icon" % value)
		assert_eq(icon.texture.resource_path, VALUE_ICONS[value], value)
		assert_true(label.get_index() > icon.get_index(), "%s after its icon" % value)
	phone.free()


## A longer year or points text must not add a row: the bar would grow and push the
## board down while the clock ticks.
func test_long_year_and_points_keep_the_bar_height() -> void:
	var phone := _open(MapScreenScene)
	await Phone.lay_out()
	var bar: Control = Phone.screen_of(phone).get_node("%TopBar")
	var values: Control = bar.get_node("%Values")
	var before := values.size.y
	(bar.get_node("%Turn") as Label).text = "Year 1,234,567"
	(bar.get_node("%Points") as Label).text = "12,345 EP"
	await Phone.lay_out()
	assert_eq(values.size.y, before, "the values keep their height")
	phone.free()


func test_the_tree_bar_has_the_values_and_the_x_last() -> void:
	var phone := _open(TreeScreenScene)
	await Phone.lay_out()
	var bar: Control = Phone.screen_of(phone).get_node("%TopBar")
	var names: Array[String] = []
	for child: Node in bar.get_children():
		names.append(child.name)
	assert_eq(names, ["Values", "BackButton"] as Array[String])
	phone.free()


func test_neither_screen_has_a_stats_button() -> void:
	for scene: PackedScene in [MapScreenScene, TreeScreenScene]:
		var phone := _open(scene)
		var screen := Phone.screen_of(phone)
		assert_eq(screen.find_child("StatsButton", true, false), null, scene.resource_path)
		phone.free()


func test_a_tap_on_the_values_opens_the_species_sheet_and_a_second_tap_closes_it() -> void:
	for scene: PackedScene in [MapScreenScene, TreeScreenScene]:
		var phone := _open(scene)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		_answer_the_choice(screen)
		var sheet: Control = screen.get_node("SpeciesSheet")
		_tap_on(phone, screen.get_node("%TopBar/%Values"))
		assert_true(sheet.visible, "%s: the sheet opens" % scene.resource_path)
		await Phone.lay_out()
		_tap_on(phone, screen.get_node("%TopBar/%Values"))
		assert_true(not sheet.visible, "%s: a second tap closes it" % scene.resource_path)
		phone.free()


## On the map the whole glass panel is the tap target, its rounded ends included.
func test_a_tap_on_either_end_of_the_values_panel_opens_the_species_sheet() -> void:
	for end: float in [0.0, 1.0]:
		var phone := _open(MapScreenScene)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		_answer_the_choice(screen)
		var panel := (screen.get_node("%ValuesPanel") as Control).get_global_rect()
		var at := Vector2(lerpf(panel.position.x + 4, panel.end.x - 4, end), panel.get_center().y)
		_tap_at(phone, at)
		assert_true(screen.get_node("SpeciesSheet").visible, "a tap at end %d opens it" % end)
		phone.free()


func test_the_values_say_stats() -> void:
	var phone := _open(MapScreenScene)
	var screen := Phone.screen_of(phone)
	assert_eq((screen.get_node("%TopBar/%Values") as Control).tooltip_text, "Stats")
	assert_eq((screen.get_node("%ValuesPanel") as Control).tooltip_text, "Stats")
	phone.free()


func test_the_sheets_close_button_closes_it_on_the_tree() -> void:
	var phone := _open(TreeScreenScene)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var sheet: Control = screen.get_node("SpeciesSheet")
	screen.get_node("%TopBar").stats_pressed.emit()
	(sheet.find_child("SpeciesCloseButton", true, false) as Button).pressed.emit()
	assert_true(not sheet.visible, "Close closes it")
	phone.free()


## The trait card stays open under the Species sheet, as it was.
func test_the_species_sheet_opens_over_the_trait_sheet() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	screen.try_on(_open_choice(game, "body"))
	screen.get_node("%TopBar").stats_pressed.emit()
	var species: Control = screen.get_node("SpeciesSheet")
	var traits: Control = screen.get_node("%CardPanel")
	assert_true(species.visible and traits.is_visible_in_tree(), "both open")
	var page: Control = screen.get_node("Margin")
	assert_true(page.is_ancestor_of(traits), "the card lies on the page")
	assert_true(species.get_index() > page.get_index(), "the Species sheet lies on top")
	phone.free()


func test_with_each_cover_open_the_map_bar_shows_above_it() -> void:
	for cover_name: String in MAP_COVERS:
		var phone := _open(MapScreenScene)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var opener: Control = screen.get_node(MAP_COVERS[cover_name])
		if opener.has_signal("stats_pressed"):
			opener.emit_signal("stats_pressed")
		else:
			(opener as Button).pressed.emit()
		await Phone.lay_out()
		_assert_bar_above(screen, screen.get_node(cover_name), cover_name)
		phone.free()


func test_with_the_species_sheet_open_the_tree_bar_shows_above_it() -> void:
	var phone := _open(TreeScreenScene)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%TopBar").stats_pressed.emit()
	await Phone.lay_out()
	_assert_bar_above(screen, screen.get_node("SpeciesSheet"), "SpeciesSheet")
	phone.free()


## On the map the book's dim lies over the bar: a tap on the values only closes the book.
func test_a_tap_on_the_values_with_the_book_open_only_closes_the_book() -> void:
	var phone := _open(MapScreenScene)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	_answer_the_choice(screen)
	screen.get_node("%HistoryButton").pressed.emit()
	await Phone.lay_out()
	var history: Control = screen.get_node("HistoryPanel")
	var globe: Control = screen.get_node("%GlobeButton")
	assert_true(history.get_global_rect().encloses(globe.get_global_rect()), "it covers the rail")
	_tap_on(phone, screen.get_node("%TopBar/%Values"))
	assert_true(not history.visible, "the book closes")
	assert_true(not screen.get_node("SpeciesSheet").visible, "the Species sheet stays shut")
	phone.free()


## In the tree the sheet's dim lies over the X: a tap there closes the sheet, not the tree.
func test_a_tap_on_the_shaded_x_closes_the_sheet_and_keeps_the_tree() -> void:
	var phone := _open(TreeScreenScene)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%TopBar").stats_pressed.emit()
	await Phone.lay_out()
	_tap_on(phone, screen.get_node("%BackButton"))
	assert_true(not screen.get_node("SpeciesSheet").visible, "the sheet closes")
	assert_true(screen.is_inside_tree(), "the tree stays open")
	assert_eq(Phone.screen_of(phone), screen, "no other screen took its place")
	phone.free()


## The Menu opens left of its button, a gap below the bar, on the screen.
func test_the_menu_opens_beside_its_button() -> void:
	var phone := _open(MapScreenScene)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	var button: Control = screen.get_node("%BurgerButton")
	_tap_on(phone, button)
	await Phone.lay_out()
	var menu: Control = screen.get_node("%BurgerMenu")
	assert_true(menu.visible, "the Menu opens")
	var rect := menu.get_global_rect()
	assert_true(rect.end.x <= button.get_global_rect().position.x, "left of the button")
	assert_true(Rect2(Vector2.ZERO, Vector2(Phone.SIZE)).encloses(rect), "on the screen")
	var bar := (screen.get_node("%ValuesPanel") as Control).get_global_rect()
	assert_eq(roundi(rect.position.y), roundi(bar.end.y) + FullScreenSheet.GAP, "below the bar")
	phone.free()


## The first step of the tree the species can evolve now, or "" when none is open.
func _open_choice(game: RefCounted, tree_id: String) -> String:
	for choice: Dictionary in game.three.growth.choices(tree_id):
		if choice["open"]:
			return choice["id"]
	return ""


## What lies on the screen of a cover, its sheet below the bar, starts below the bar.
func _assert_bar_above(screen: Control, cover: Control, label: String) -> void:
	var bar: Control = screen.get_node("%TopBar")
	assert_true(cover.visible, "%s opens" % label)
	assert_true(bar.is_visible_in_tree(), "%s: the bar shows" % label)
	var bottom := bar.get_global_rect().end.y
	assert_true(bottom > 0.0, "%s: the bar has a height" % label)
	var sheet: Control = cover.get_node_or_null("Sheet")
	var top := (sheet if sheet != null else cover).get_global_rect().position.y
	assert_true(
		top >= bottom - Phone.SLACK,
		"%s starts at %d, before the bar ends at %d" % [label, top, bottom]
	)


func _open(scene: PackedScene) -> SubViewport:
	var game := GameState.new_game(42, true)
	return Phone.open(scene, func(screen: Control) -> void: screen.start_with(game))


## Seed 42 opens the map on a choice, whose popup takes every tap until it is answered.
static func _answer_the_choice(screen: Control) -> void:
	var stay: Button = screen.get_node_or_null("%StayButton")
	if stay != null:
		stay.pressed.emit()


static func _tap_on(phone: SubViewport, control: Control) -> void:
	_tap_at(phone, control.get_global_rect().get_center())


static func _tap_at(phone: SubViewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		phone.push_input(click, true)
