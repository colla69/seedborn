## The looks of the panels that float on the map screen's board as glass (#513): the round
## rail buttons, the values panel as tall as they are, and the segmented mood and speed bars.
## Beside map_screen.gd, which has reached the file length lint allows.
extends RefCounted

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

## The look of an empty scroll for fit_scroll: none.
static var _no_glass: StyleBox


## Rounds every rail button, and gives the values and the bars their glass. The values
## panel fills the room up to the rail, and the whole panel opens the Species sheet.
static func dress(top_bar: Control, rail: Control, values: Control, bars: Array[Control]) -> void:
	for button: Button in rail.get_children():
		make_round(button)
	top_bar.take_taps_on(values)
	# One line, cut short, so a long text neither widens the panel nor makes it taller.
	var survival: Label = top_bar.get_node("%Survival")
	survival.autowrap_mode = TextServer.AUTOWRAP_OFF
	survival.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# No room above and below, so the values are as tall as the rail's buttons.
	var values_glass := FullScreenSheet.strip_glass()
	values_glass.content_margin_top = 0
	values_glass.content_margin_bottom = 0
	values.add_theme_stylebox_override("panel", values_glass)
	values.custom_minimum_size.y = FindSpeciesButton.SIDE
	for bar: Control in bars:
		var glass := FullScreenSheet.glass()
		glass.set_content_margin_all(0)
		bar.add_theme_stylebox_override("panel", glass)


## On a wide screen the bottom stack is at most MAX_WIDTH wide; its container centers it.
static func fit_bottom(bottom: Control, column: Control) -> void:
	bottom.custom_minimum_size.x = minf(column.size.x, FullScreenSheet.MAX_WIDTH)


## The part of the board no panel covers, in the board's own space: below the top-left stack,
## left of the rail and above the bottom stack, each with a GAP.
static func clear_area(top_left: Control, rail: Control, bottom: Control, board: Control) -> Rect2:
	var gap := float(FullScreenSheet.GAP)
	var left := top_left.global_position.x
	var top := top_left.get_global_rect().end.y + gap
	var right := rail.global_position.x - gap
	var lowest := bottom.global_position.y - gap
	var room := Vector2(maxf(right - left, 0.0), maxf(lowest - top, 0.0))
	return Rect2(Vector2(left, top) - board.global_position, room)


## The scroll in glass is only as tall as its content, up to most, and then scrolls. At most
## 0 it takes no room and turns see-through, without the glass, whose margins alone would hold
## it open, but stays in the tree, so its content still reports its height when it changes.
static func fit_scroll(scroll: ScrollContainer, glass: StyleBox, most: float) -> void:
	if _no_glass == null:
		_no_glass = StyleBoxEmpty.new()
	var style: StyleBox = glass if most > 0.0 else _no_glass
	if scroll.get_theme_stylebox("panel") != style:
		scroll.add_theme_stylebox_override("panel", style)
	var content: Control = scroll.get_child(0)
	var height := content.get_combined_minimum_size().y + style.get_minimum_size().y
	height = minf(height, most)
	if scroll.custom_minimum_size.y != height:
		scroll.custom_minimum_size.y = height
	scroll.self_modulate.a = 1.0 if most > 0.0 else 0.0


## menu left of the button, its top GAP below the bar, so it leaves the values free, and kept
## on the screen.
static func place_beside(menu: Control, button: Control, bar: Control, screen: Control) -> void:
	menu.reset_size()
	var below_bar := bar.get_global_rect().end.y + FullScreenSheet.GAP
	var top := minf(below_bar, screen.get_global_rect().end.y - menu.size.y)
	var left := button.global_position.x - FullScreenSheet.GAP - menu.size.x
	menu.global_position = Vector2(left, top)


## A toggle button of a segmented bar, named and labelled from item, added to bar.
static func segment(bar: Control, item: Dictionary, group: ButtonGroup, least: Vector2) -> Button:
	var button := Button.new()
	button.name = item["name"]
	button.text = item["text"]
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = least
	make_segment(button)
	bar.add_child(button)
	return button


static func make_round(button: Button) -> void:
	var palette := PlanetPalette.current()
	var glass: Color = palette["glass"]
	var foam: Color = palette["foam"]
	var radius := int(FindSpeciesButton.SIDE / 2.0)
	var looks := {&"normal": glass, &"hover": glass.lightened(0.1), &"pressed": foam}
	for state: StringName in looks:
		button.add_theme_stylebox_override(state, PlanetPalette.box(looks[state], foam, radius, 8))
	button.custom_minimum_size = Vector2(FindSpeciesButton.SIDE, FindSpeciesButton.SIDE)


## A button of a segmented bar: no box of its own, so only the chosen one shows the
## theme's filled pressed look.
static func make_segment(button: Button) -> void:
	for state: StringName in [&"normal", &"hover", &"disabled", &"focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
