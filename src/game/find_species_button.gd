## The "my location" button of the map: a dot in a ring. A tap brings the map, or turns
## the globe, back to the region where most of the player's species lives, north up.
##
##   var find := FindSpeciesButton.new()
##   find.pressed.connect(func() -> void: board.find_species())
##   find.place_at_bottom_right(Vector2(704, 900))
##   var home := FindSpeciesButton.home_of(game.populations)
extends Button

const RING_COLOR := Color("f2f2f2")
const DOT_COLOR := Color("0a84ff")
const BACK_COLOR := Color(0, 0, 0, 0.55)
## The button's side, in px: the size of the round buttons on the map's rail.
const SIDE := 76.0
## Seconds the map glides, or the globe turns, to the species.
const GLIDE_SECONDS := 0.4


func _init() -> void:
	name = "FindSpeciesButton"
	tooltip_text = "Your species: tap to find it"
	focus_mode = Control.FOCUS_NONE
	flat = true
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size


## Places the button with its bottom right corner at corner, in px in its parent.
func place_at_bottom_right(corner: Vector2) -> void:
	position = corner - Vector2(SIDE, SIDE)


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, size.x * 0.48, BACK_COLOR)
	draw_mark(self, center, size.x * 0.32)


## The mark around center, reach the ring's radius: a dot in a ring.
static func draw_mark(canvas: CanvasItem, center: Vector2, reach: float) -> void:
	canvas.draw_arc(center, reach, 0.0, TAU, 32, RING_COLOR, maxf(reach * 0.18, 1.0), true)
	canvas.draw_circle(center, reach * 0.45, DOT_COLOR)


## The region with the most of the species, the lowest id on a tie, or -1 when none lives.
static func home_of(populations: Dictionary) -> int:
	var home := -1
	var most := 0.0
	for region_id: int in populations:
		var size_here: float = populations[region_id]
		if size_here <= 0.0:
			continue
		if size_here > most or (size_here == most and region_id < home):
			home = region_id
			most = size_here
	return home
