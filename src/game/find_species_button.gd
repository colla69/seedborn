## The "my location" button of the map: a dot in a ring. A tap brings the map, or turns
## the globe, back to the region where most of the player's species lives.
##
##   var find := FindSpeciesButton.new()
##   find.pressed.connect(func() -> void: board.find_species())
##   var home := FindSpeciesButton.home_of(game.populations)
extends Button

const CompassButton := preload("res://src/game/compass_button.gd")

const RING_COLOR := Color("f2f2f2")
const DOT_COLOR := Color("0a84ff")
## Seconds the map glides, or the globe turns, to the species.
const GLIDE_SECONDS := 0.4


func _init() -> void:
	name = "FindSpeciesButton"
	tooltip_text = "Your species: tap to find it"
	focus_mode = Control.FOCUS_NONE
	flat = true
	custom_minimum_size = Vector2(CompassButton.SIDE, CompassButton.SIDE)
	size = custom_minimum_size


## Places the button under the compass at its parent's top right, gap px from the corner and
## from the compass.
func place_under_compass(gap: float) -> void:
	var side := CompassButton.SIDE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -side - gap
	offset_right = -gap
	offset_top = gap * 2.0 + side
	offset_bottom = (gap + side) * 2.0


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, size.x * 0.42, CompassButton.BACK_COLOR)
	draw_mark(self, center, size.x * 0.3)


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
