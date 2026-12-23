## The looks of the panels that float on the map screen's board as glass (#513): the round
## rail buttons, the values panel as tall as they are, and the segmented mood and speed bars.
## Beside map_screen.gd, which has reached the file length lint allows.
extends RefCounted

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")


## Moves Stats from the top bar to the top of the rail, rounds every rail button, and gives
## the values and the bars their glass.
static func dress(top_bar: Control, rail: Control, values: Control, bars: Array[Control]) -> void:
	var stats: Button = top_bar.get_node("StatsButton")
	stats.reparent(rail, false)
	rail.move_child(stats, 0)
	# Its owner keeps %StatsButton reachable by name from the screen.
	stats.owner = rail.owner
	for button: Button in rail.get_children():
		make_round(button)
	# The values panel is only as wide as its text.
	top_bar.get_node("%Turn").text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	top_bar.get_node("%Survival").autowrap_mode = TextServer.AUTOWRAP_OFF
	# No room above and below, so the values, the tap target of the Species sheet, are as
	# tall as the rail's buttons.
	var values_glass := FullScreenSheet.strip_glass()
	values_glass.content_margin_top = 0
	values_glass.content_margin_bottom = 0
	values.add_theme_stylebox_override("panel", values_glass)
	values.custom_minimum_size.y = FindSpeciesButton.SIDE
	for bar: Control in bars:
		var glass := FullScreenSheet.glass()
		glass.set_content_margin_all(0)
		bar.add_theme_stylebox_override("panel", glass)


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
