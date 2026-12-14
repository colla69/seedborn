## The small marks on a trait node of the skill tree, each drawn on a layer of its own
## over the node, and the round badges of the map, such as the "or" of a trait with an
## opposite.
##
##   ground.draw.connect(TraitMarks.draw_ground.bind(ground, NODE_SIZE.x))
##   TraitMarks.draw_badge(layer, center, 16.0, Color.ORANGE, "or", 15, background)
extends RefCounted

## A small hex in the top right corner of a trait that opens closed ground on the map.
const GROUND_COLOR := Color("ffe14d")
const GROUND_RADIUS := 9.0
## A small diamond in the top left corner of a rarity, a handwritten trait.
const RARE_COLOR := Color("c9a2ff")
const RARE_RADIUS := 8.0
## A small triangle pointing down in the top middle of a trait the story said is fading.
const DRIFT_COLOR := Color("ff9a5c")
const DRIFT_RADIUS := 8.0
const BADGE_RING_WIDTH := 3.0


## A small hex in the top right corner: the trait opens closed ground on the map.
static func draw_ground(mark: Control, node_width: float) -> void:
	var center := Vector2(node_width - GROUND_RADIUS * 1.6, GROUND_RADIUS * 1.6)
	mark.draw_colored_polygon(_polygon(center, GROUND_RADIUS, 6, -90.0), GROUND_COLOR)


## A small diamond in the top left corner: the trait is a rarity.
static func draw_rare(mark: Control) -> void:
	var center := Vector2(RARE_RADIUS * 1.8, RARE_RADIUS * 1.8)
	mark.draw_colored_polygon(_polygon(center, RARE_RADIUS, 4, 0.0), RARE_COLOR)


## A small triangle pointing down in the top middle: the trait is fading by drift.
static func draw_drift(mark: Control, node_width: float) -> void:
	var center := Vector2(node_width / 2, DRIFT_RADIUS * 1.6)
	mark.draw_colored_polygon(_polygon(center, DRIFT_RADIUS, 3, 90.0), DRIFT_COLOR)


## A ring on the background with a short text in it, all in the colour.
static func draw_badge(
	layer: Control,
	center: Vector2,
	radius: float,
	color: Color,
	text: String,
	font_size: int,
	background: Color
) -> void:
	layer.draw_circle(center, radius, background)
	layer.draw_circle(center, radius, color, false, BADGE_RING_WIDTH)
	var font := layer.get_theme_default_font()
	var baseline := center + Vector2(-radius, font.get_ascent(font_size) / 2 - 2)
	layer.draw_string(
		font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, font_size, color
	)


static func _polygon(
	center: Vector2, radius: float, corners: int, first_degrees: float
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner: int in corners:
		var angle := deg_to_rad(360.0 / corners * corner + first_degrees)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
