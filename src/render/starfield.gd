## A field of stars in three layers, far to near, behind the globe page. The seed lays out
## the stars. Near stars move more than far ones when the globe turns or the page scrolls,
## which gives the sky depth. The field wraps: a star shifted past an edge comes back at the
## other side. It draws with circles only, so it runs on the web build's renderer.
##
##   var stars := Starfield.new()
##   stars.lay_out(world_seed)
##   add_child(stars)
##   stars.turn(40.0)          # the globe's surface moved 40 px sideways
##   stars.scroll_to(300.0)    # the page scrolled 300 px down
extends Control

const SeedRng := preload("res://src/core/seed_rng.gd")

## Per layer, far to near.
const COUNTS: Array[int] = [160, 60, 20]
const RADII: Array[float] = [1.0, 1.5, 2.5]
const ALPHAS: Array[float] = [0.35, 0.6, 0.9]
## How far a layer moves for each pixel the globe's surface or the page moves.
const DEPTHS: Array[float] = [0.05, 0.15, 0.35]
const COLORS: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.78, 0.86, 1.0),
	Color(1.0, 0.92, 0.72),
]
## One star in this many of the near layer has a soft glow around it.
const GLOW_ONE_IN := 4
const GLOW_RADIUS_FACTOR := 3.5
const GLOW_ALPHA := 0.12
## A star's radius varies by up to this share around its layer's radius.
const RADIUS_SPREAD := 0.3
## Positions are drawn as fractions of the field in steps this fine.
const STEPS := 10000
const NEAR_LAYER := 2

## Per layer, an Array of stars: {"at": Vector2 in [0, 1), "radius", "color", "glow"}.
var _layers: Array[Array] = []
var _turned := 0.0
var _scrolled := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func lay_out(world_seed: int) -> void:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "starfield"))
	_layers.clear()
	for layer: int in COUNTS.size():
		var stars: Array[Dictionary] = []
		for i: int in COUNTS[layer]:
			var at := Vector2(_fraction(rng), _fraction(rng))
			var spread := (_fraction(rng) * 2.0 - 1.0) * RADIUS_SPREAD
			var color: Color = rng.pick(COLORS)
			color.a = ALPHAS[layer]
			var glow := layer == NEAR_LAYER and rng.next_int(GLOW_ONE_IN) == 0
			stars.append(
				{"at": at, "radius": RADII[layer] * (1.0 + spread), "color": color, "glow": glow}
			)
		_layers.append(stars)
	queue_redraw()


## The globe's surface moved this many pixels sideways.
func turn(pixels: float) -> void:
	_turned += pixels
	queue_redraw()


## The page has scrolled this many pixels down from its top.
func scroll_to(pixels: float) -> void:
	_scrolled = pixels
	queue_redraw()


func layer_count() -> int:
	return _layers.size()


func star_count() -> int:
	var count := 0
	for stars: Array in _layers:
		count += stars.size()
	return count


## Where each star of the layer is drawn now, in the field's pixels.
func positions(layer: int) -> PackedVector2Array:
	var shift := layer_shift(layer)
	var result := PackedVector2Array()
	for star: Dictionary in _layers[layer]:
		result.append(_place(star["at"], shift))
	return result


## How far the layer has moved from its laid-out place: sideways with the turns, up with
## the scroll.
func layer_shift(layer: int) -> Vector2:
	return Vector2(_turned, -_scrolled) * DEPTHS[layer]


## Stars as they are, for a test that compares two skies.
func stars_of(layer: int) -> Array:
	return _layers[layer].duplicate(true)


func _draw() -> void:
	for layer: int in _layers.size():
		var shift := layer_shift(layer)
		for star: Dictionary in _layers[layer]:
			var at := _place(star["at"], shift)
			var radius: float = star["radius"]
			var color: Color = star["color"]
			if star["glow"]:
				var glow := color
				glow.a = GLOW_ALPHA
				draw_circle(at, radius * GLOW_RADIUS_FACTOR, glow)
			draw_circle(at, radius, color)


func _place(at: Vector2, shift: Vector2) -> Vector2:
	var moved := at * size + shift
	if size.x <= 0.0 or size.y <= 0.0:
		return moved
	return Vector2(fposmod(moved.x, size.x), fposmod(moved.y, size.y))


static func _fraction(rng: SeedRng) -> float:
	return float(rng.next_int(STEPS)) / STEPS
