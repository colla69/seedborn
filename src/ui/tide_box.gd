## A box of the Tide glass look: glass with a clear foam line on its edge and a fainter one
## just outside it, like the coast on the map. outset moves both lines out past the edge,
## as for a focus ring around a button.
##
##   var box := TideBox.new()
##   box.setup(glass, foam, 20)
##   var fill: Color = box.fill
@tool
extends StyleBox

const LINE := 2
const GAP := 4
const OUTER_LINE := 2
const OUTER_ALPHA := 0.42
const GAP_ALPHA := 0.45

@export var fill := Color.TRANSPARENT:
	set(value):
		fill = value
		_build()
@export var line := Color.TRANSPARENT:
	set(value):
		line = value
		_build()
## The width of the clear line, such as a wider one that marks a chosen card.
@export var line_width := LINE:
	set(value):
		line_width = value
		_build()
@export var radius := 0:
	set(value):
		radius = value
		_build()
@export var outset := 0:
	set(value):
		outset = value
		_build()

var _inner := StyleBoxFlat.new()
var _outer := StyleBoxFlat.new()


func setup(fill_color: Color, line_color: Color, corner_radius: int) -> void:
	fill = fill_color
	line = line_color
	radius = corner_radius


func _build() -> void:
	_inner.bg_color = fill
	_inner.draw_center = fill.a > 0.0
	_inner.border_color = line
	_inner.set_border_width_all(line_width)
	_inner.set_corner_radius_all(radius + outset)
	_inner.set_expand_margin_all(outset)
	_outer.bg_color = Color(fill, GAP_ALPHA * fill.a)
	_outer.draw_center = false
	_outer.border_color = Color(line, OUTER_ALPHA * line.a)
	_outer.set_border_width_all(OUTER_LINE)
	_outer.set_corner_radius_all(radius + outset + GAP)
	_outer.set_expand_margin_all(outset + GAP)
	emit_changed()


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	_outer.draw(to_canvas_item, rect)
	_inner.draw(to_canvas_item, rect)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(outset + GAP)
