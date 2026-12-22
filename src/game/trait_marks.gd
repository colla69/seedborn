## The small marks on a trait card of the skill tree, each drawn in the middle of a small
## control of its own on the card's top edge, and the round badges of the map, such as the
## "or" of a trait with an opposite.
##
##   ground.draw.connect(TraitMarks.draw_ground.bind(ground))
##   TraitMarks.draw_badge(layer, center, 16.0, Color.ORANGE, "or", 15, background)
extends RefCounted

## A small hex on a trait that opens closed ground on the map.
const GROUND_COLOR := Color("ffe14d")
const GROUND_RADIUS := 9.0
## A small diamond on a rarity, a handwritten trait.
const RARE_COLOR := Color("c9a2ff")
const RARE_RADIUS := 8.0
## A small triangle pointing down on a trait the story said is fading.
const DRIFT_COLOR := Color("ff9a5c")
const DRIFT_RADIUS := 8.0
const BADGE_RING_WIDTH := 3.0


## A small hex: the trait opens closed ground on the map.
static func draw_ground(mark: Control) -> void:
	mark.draw_colored_polygon(_polygon(mark.size / 2, GROUND_RADIUS, 6, -90.0), GROUND_COLOR)


## A small diamond: the trait is a rarity.
static func draw_rare(mark: Control) -> void:
	mark.draw_colored_polygon(_polygon(mark.size / 2, RARE_RADIUS, 4, 0.0), RARE_COLOR)


## A small triangle pointing down: the trait is fading by drift.
static func draw_drift(mark: Control) -> void:
	mark.draw_colored_polygon(_polygon(mark.size / 2, DRIFT_RADIUS, 3, 90.0), DRIFT_COLOR)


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
