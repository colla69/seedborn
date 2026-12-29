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
		var own := button.get_theme_stylebox(&"normal")
		var box := _with_margins_of(_box, own)
		var open_box := _with_margins_of(_open_box, own)
		for state: StringName in [&"normal", &"hover"]:
			button.add_theme_stylebox_override(state, box)
		for state: StringName in [&"pressed", &"hover_pressed"]:
			button.add_theme_stylebox_override(state, open_box)
	else:
		button.remove_meta(META)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			button.remove_theme_stylebox_override(state)


## The gold box with the inner margins of own, so a button with margins of its own, such as
## a tab, keeps its layout when it glows. The box itself when they are the same.
static func _with_margins_of(box: StyleBox, own: StyleBox) -> StyleBox:
	var sides: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	if sides.all(func(side: Side) -> bool: return box.get_margin(side) == own.get_margin(side)):
		return box
	var fitted := box.duplicate() as StyleBox
	for side: Side in sides:
		fitted.set_content_margin(side, own.get_margin(side))
	return fitted


static func _edge(fill: Color) -> StyleBox:
	var gold := PlanetPalette.box(
		fill, PlanetPalette.ACTION, PlanetPalette.BUTTON_RADIUS, PlanetPalette.BUTTON_MARGIN
	)
	gold.line_width = LINE_WIDTH
	return gold
