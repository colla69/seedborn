## The hex board's compass: a needle whose red half points north on the board. A tap turns
## the board north up again.
##
##   var compass := CompassButton.new()
##   compass.north_up = not board.flipped
extends Button

const NORTH_COLOR := Color("ff3b30")
const SOUTH_COLOR := Color("f2f2f2")
const BACK_COLOR := Color(0, 0, 0, 0.55)
## The button's side, in px: tall enough to tap on a phone.
const SIDE := 88.0

var north_up := true:
	set(value):
		north_up = value
		queue_redraw()


func _init() -> void:
	name = "CompassButton"
	tooltip_text = "Compass: tap to turn north up"
	focus_mode = Control.FOCUS_NONE
	flat = true
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, size.x * 0.42, BACK_COLOR)
	draw_needle(self, center, size.x * 0.34, north_up)


## A needle around center, reach long each way: the red north half up when north_up,
## down otherwise.
static func draw_needle(canvas: CanvasItem, center: Vector2, reach: float, up: bool) -> void:
	var north := Vector2(0, -reach if up else reach)
	var side := Vector2(reach * 0.3, 0)
	canvas.draw_colored_polygon(
		PackedVector2Array([center + north, center + side, center - side]), NORTH_COLOR
	)
	canvas.draw_colored_polygon(
		PackedVector2Array([center - north, center - side, center + side]), SOUTH_COLOR
	)
