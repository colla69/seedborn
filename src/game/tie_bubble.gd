## The bubble over a trait card of the tree that names every opposite of the trait. It
## stands above the card, or below it when there is no room above, always whole inside the
## screen, and takes no input.
##
##   var bubble := TieBubble.new()
##   add_child(bubble)
##   bubble.show_over("You can't hold this together with Brine Knob.", card_rect, screen_rect)
extends Panel

const FONT_SIZE := 20
## The widest the bubble gets, its padding included.
const MAX_WIDTH := 480.0
const PADDING := 14
const GAP := 8.0
const CORNER := 12
const FILL := Color("1c2129")
const BORDER_COLOR := Color("ff9f43")
const BORDER_WIDTH := 2
const TEXT_COLOR := Color("f1f2f6")

var _words := ""
var _width := 0.0


func _init() -> void:
	name = "TieBubble"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.border_color = BORDER_COLOR
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(CORNER)
	add_theme_stylebox_override("panel", style)


## Shows the text over the card, both rects in the coordinates of the bubble's parent.
func show_over(words: String, card: Rect2, screen: Rect2) -> void:
	_words = words
	var font := get_theme_font("font")
	var room := minf(MAX_WIDTH, screen.size.x) - 2 * PADDING
	var line := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	_width = minf(ceilf(line) + 1, room)
	# The text is drawn, not a Label: a wrapping Label measured its height at a stale
	# width and made the bubble thousands of pixels high.
	var lines := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, _width, FONT_SIZE)
	size = Vector2(_width, ceilf(lines.y)) + Vector2.ONE * 2 * PADDING
	position = place(size, card, screen)
	visible = true
	queue_redraw()


func text() -> String:
	return _words


func _draw() -> void:
	var font := get_theme_font("font")
	var top := PADDING + font.get_ascent(FONT_SIZE)
	draw_multiline_string(
		font,
		Vector2(PADDING, top),
		_words,
		HORIZONTAL_ALIGNMENT_LEFT,
		_width,
		FONT_SIZE,
		-1,
		TEXT_COLOR
	)


## Where a bubble of the size stands: centred over the card, or under it when there is no
## room above, and moved sideways and up or down until it is whole inside the screen.
static func place(bubble: Vector2, card: Rect2, screen: Rect2) -> Vector2:
	var x := clampf(card.get_center().x - bubble.x / 2, screen.position.x, screen.end.x - bubble.x)
	var y := card.position.y - GAP - bubble.y
	if y < screen.position.y:
		y = card.end.y + GAP
	y = clampf(y, screen.position.y, screen.end.y - bubble.y)
	return Vector2(x, y)
