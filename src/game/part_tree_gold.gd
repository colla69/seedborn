## The gold edge of the part-tree screen's buttons: a tab, a part, a pill or a tile that
## gives what the group needs.
##
##   var gold := PartTreeGold.new(PlanetPalette.current())
##   gold.mark(button, true)
extends RefCounted

const PlanetPalette := preload("res://src/ui/planet_palette.gd")

const LINE_WIDTH := 4
const META := &"glows"

var _box: StyleBox
var _open_box: StyleBox


func _init(palette: Dictionary) -> void:
	_box = _edge(palette["button"])
	_open_box = _edge(palette["foam"])


## Gives the button a gold edge, or takes it off, only when that changed.
func mark(button: Button, glows: bool) -> void:
	if glows == button.has_meta(META):
		return
	if glows:
		button.set_meta(META, true)
		for state: StringName in [&"normal", &"hover"]:
			button.add_theme_stylebox_override(state, _box)
		for state: StringName in [&"pressed", &"hover_pressed"]:
			button.add_theme_stylebox_override(state, _open_box)
	else:
		button.remove_meta(META)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			button.remove_theme_stylebox_override(state)


static func _edge(fill: Color) -> StyleBox:
	var gold := PlanetPalette.box(
		fill, PlanetPalette.ACTION, PlanetPalette.BUTTON_RADIUS, PlanetPalette.BUTTON_MARGIN
	)
	gold.line_width = LINE_WIDTH
	return gold
