## Draws the border along one side of a hex: a smooth wobbly line from the seed, the land
## moved up to it, and the look BiomeBorders.kind() picks for the two biomes.
##   var line := BorderStrip.smooth(seed, id, side, [corner_a, corner_b], leaves)
##   BorderStrip.draw(canvas, line, [corner_a, corner_b], center, biomes, fills)
## All widths are in hex radii; the side's length is one radius.
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const BiomeBorders := preload("res://src/render/biome_borders.gd")
const MapLight := preload("res://src/render/map_light.gd")

## The points between the corners, each pushed sideways by at most WOBBLE. Few and
## gentle, so the curve through them never turns sharply: with 6 points of 0.12 it turned
## by up to 70° from one drawn piece to the next.
const INNER_POINTS := 2
const WOBBLE := 0.08
## The draws' resolution: an offset is one of 2 × STEPS + 1 values from -WOBBLE to WOBBLE.
const STEPS := 1000
## The drawn pieces of the curve from one offset to the next.
const PIECES := 8

const COAST_WIDTH := 0.18
const FOAM_WIDTH := 0.04
const FOAM_COLOR := Color(1, 1, 1, 0.75)
## The second, fainter foam line: its middle lies this many FOAM_WIDTHs from the shore.
const FAR_FOAM_DISTANCE := 2.5
const FAR_FOAM_ALPHA := 0.3
const FADE_WIDTH := 0.25
const RIM_WIDTH := 0.12
const RIM_COLOR := Color("221c1a")
const GLOW_WIDTH := 0.03
const GLOW_COLOR := Color("ff8c1a", 0.5)
## A cliff's face: a band on the high side, lighter than the high land where it turns to
## MapLight, darker where it turns away, by up to FACE_SHADE.
const CLIFF_FACE_WIDTH := 0.08
const FACE_SHADE := 0.3
## A cliff's shadow on the low land at its foot, where the light falls from the high side.
const SHADOW_WIDTH := 0.15
const SHADOW_DARKEN := 0.3


## A band of a line's shape, from the line out by width, fading from colour from to to.
class Band:
	var line: PackedVector2Array
	var width: Vector2
	var from: Color
	var to: Color

	func _init(at: PackedVector2Array, across: Vector2, start: Color, end: Color) -> void:
		line = at
		width = across
		from = start
		to = end


## The border of one hex side along line, from smooth(). biomes and fills hold the hex at
## center first and the hex across second: their biome ids and their base colours.
static func draw(
	canvas: CanvasItem,
	line: PackedVector2Array,
	ends: PackedVector2Array,
	center: Vector2,
	biomes: PackedStringArray,
	fills: PackedColorArray
) -> void:
	var out := ((ends[0] + ends[1]) / 2.0 - center).normalized()
	var radius := ends[0].distance_to(ends[1])
	_fill_bulges(canvas, line, ends, out, fills)
	match BiomeBorders.kind(biomes[0], biomes[1]):
		BiomeBorders.COAST:
			_draw_coast(canvas, line, out * radius, biomes, fills)
		BiomeBorders.WATER_FADE, BiomeBorders.BLEND:
			_draw_fade(canvas, line, out * radius, fills)
		BiomeBorders.HOT_RIM:
			_draw_hot_rim(canvas, line, out * radius, biomes, fills)
		BiomeBorders.CLIFF:
			_draw_cliff(canvas, line, out * radius, biomes, fills)


## The side's wobble drawn as a curve through its offsets, PIECES points to each step, with
## its ends on the corners. leaves holds, for each end, the direction the curve leaves that
## corner along the side, or Vector2.ZERO to let it head for its first offset. Two sides
## that leave a corner in opposite directions meet there without a bend.
static func smooth(
	world_seed: int, region_id: int, side: int, ends: PackedVector2Array, leaves: PackedVector2Array
) -> PackedVector2Array:
	var points := wobble(world_seed, region_id, side, ends[0], ends[1])
	var last := points.size() - 1
	# Catmull-Rom: the slope at an offset points from the one before to the one after.
	var slopes := PackedVector2Array()
	for i: int in points.size():
		slopes.append((points[mini(i + 1, last)] - points[maxi(i - 1, 0)]) / 2.0)
	slopes[0] = _end_slope(points[1] - points[0], leaves[0])
	slopes[last] = -_end_slope(points[last - 1] - points[last], leaves[1])
	var curve := PackedVector2Array()
	for i: int in last:
		for piece: int in PIECES:
			var t := float(piece) / PIECES
			curve.append(_hermite(points[i], slopes[i], points[i + 1], slopes[i + 1], t))
	curve.append(points[last])
	return curve


## The side from corner from to corner to, with INNER_POINTS points between, each pushed
## sideways by at most WOBBLE hex radii. The ends sit on the corners, so borders meet.
static func wobble(
	world_seed: int, region_id: int, side: int, from: Vector2, to: Vector2
) -> PackedVector2Array:
	var rng := _stream(world_seed, region_id, side)
	var sideways := (to - from).orthogonal()
	var points := PackedVector2Array([from])
	for i: int in INNER_POINTS:
		var along := float(i + 1) / (INNER_POINTS + 1)
		var push := float(rng.next_range(-STEPS, STEPS)) / STEPS * WOBBLE
		points.append(from.lerp(to, along) + sideways * push)
	points.append(to)
	return points


## The slope at a corner leaving along leave, as long as the step to the first offset.
static func _end_slope(step: Vector2, leave: Vector2) -> Vector2:
	if leave == Vector2.ZERO:
		return step
	return leave.normalized() * step.length() * 1.5


static func _hermite(p: Vector2, m: Vector2, q: Vector2, n: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return (
		p * (2.0 * t3 - 3.0 * t2 + 1.0)
		+ m * (t3 - 2.0 * t2 + t)
		+ q * (-2.0 * t3 + 3.0 * t2)
		+ n * (t3 - t2)
	)


## One stream per hex side, labelled by the lower region id and its side.
static func _stream(world_seed: int, region_id: int, side: int) -> SeedRng:
	var border := SeedRng.derive(world_seed, "border")
	return SeedRng.new(SeedRng.derive(border, "%d:%d" % [region_id, side]))


## Paints the area between the straight side and the wobbly line in the base colour of
## the hex whose land the line pushes out, so the border really moves.
static func _fill_bulges(
	canvas: CanvasItem,
	line: PackedVector2Array,
	ends: PackedVector2Array,
	out: Vector2,
	fills: PackedColorArray
) -> void:
	for i: int in line.size() - 1:
		var p := line[i]
		var q := line[i + 1]
		var s := _onto_side(p, ends)
		var t := _onto_side(q, ends)
		var dp := (p - s).dot(out)
		var dq := (q - t).dot(out)
		if dp * dq >= 0.0:
			_triangles(canvas, [s, t, q, p], _owner(dp + dq, fills))
			continue
		var cross := p.lerp(q, dp / (dp - dq))
		_triangles(canvas, [s, cross, p], _owner(dp, fills))
		_triangles(canvas, [cross, t, q], _owner(dq, fills))


static func _onto_side(point: Vector2, ends: PackedVector2Array) -> Vector2:
	return Geometry2D.get_closest_point_to_segment_uncapped(point, ends[0], ends[1])


## Pushed outward, the hex at center owns the area; pushed inward, the hex across.
static func _owner(push: float, fills: PackedColorArray) -> Color:
	return fills[0] if push > 0.0 else fills[1]


## A coast: a sand strip that fades into the land, and two soft foam lines on the sea.
static func _draw_coast(
	canvas: CanvasItem,
	line: PackedVector2Array,
	out: Vector2,
	biomes: PackedStringArray,
	fills: PackedColorArray
) -> void:
	for band: Band in coast_bands(line, out, biomes, fills):
		_fading_band(canvas, band.line, band.width, band.from, band.to)


## The bands of a coast, each fading from its line outward: the sand from coast_color()
## at the waterline to the land's fill, then each foam line as two halves that fade from
## its middle to nothing at its edges.
static func coast_bands(
	line: PackedVector2Array, out: Vector2, biomes: PackedStringArray, fills: PackedColorArray
) -> Array[Band]:
	var land_is_here := BiomeBorders.height(biomes[0]) != BiomeBorders.WATER
	var to_land := -out if land_is_here else out
	var land := 0 if land_is_here else 1
	var sand := BiomeBorders.coast_color(biomes[land])
	var bands: Array[Band] = [Band.new(line, to_land * COAST_WIDTH, sand, fills[land])]
	var to_sea := -to_land
	bands.append_array(_soft_line(line, to_sea, FOAM_WIDTH / 2.0, FOAM_COLOR))
	var far_color := Color(FOAM_COLOR, FAR_FOAM_ALPHA)
	bands.append_array(_soft_line(line, to_sea, FOAM_WIDTH * FAR_FOAM_DISTANCE, far_color))
	return bands


## A FOAM_WIDTH wide line of colour, its middle at distance along to_sea, fading to
## nothing at both edges.
static func _soft_line(
	line: PackedVector2Array, to_sea: Vector2, distance: float, color: Color
) -> Array[Band]:
	var middle := _shifted(line, to_sea * distance)
	var half := to_sea * FOAM_WIDTH / 2.0
	var clear := Color(color, 0.0)
	return [Band.new(middle, half, color, clear), Band.new(middle, -half, color, clear)]


## Two waters, or two lands that blend: a band fading from one colour to the other, with
## no line.
static func _draw_fade(
	canvas: CanvasItem, line: PackedVector2Array, out: Vector2, fills: PackedColorArray
) -> void:
	var half := out * FADE_WIDTH / 2.0
	_fading_band(canvas, _shifted(line, -half), out * FADE_WIDTH, fills[0], fills[1])


## A hot biome: a dark rim on its side that fades into its land, with a faint glow line.
static func _draw_hot_rim(
	canvas: CanvasItem,
	line: PackedVector2Array,
	out: Vector2,
	biomes: PackedStringArray,
	fills: PackedColorArray
) -> void:
	for here: int in 2:
		if not BiomeBorders.is_hot(biomes[here]):
			continue
		var inward := -out if here == 0 else out
		_fading_band(canvas, line, inward * RIM_WIDTH, RIM_COLOR, fills[here])
		var glow := _shifted(line, inward * RIM_WIDTH / 2.0)
		canvas.draw_polyline(glow, GLOW_COLOR, out.length() * GLOW_WIDTH)


## A cliff: its face lit by MapLight on the high side, and a soft shadow on the low side
## where the light falls from the high land onto the low. No line.
static func _draw_cliff(
	canvas: CanvasItem,
	line: PackedVector2Array,
	out: Vector2,
	biomes: PackedStringArray,
	fills: PackedColorArray
) -> void:
	for band: Dictionary in cliff_bands(out, biomes, fills):
		_fading_band(canvas, line, band.width, band.from, band.to)


## The bands a cliff draws from its line, each {width, from, to} for _fading_band(): the
## face, then the shadow if the light falls from the high side onto the low side.
static func cliff_bands(
	out: Vector2, biomes: PackedStringArray, fills: PackedColorArray
) -> Array[Dictionary]:
	var high_is_here := BiomeBorders.high_side(biomes[0], biomes[1]) == biomes[0]
	var to_high := -out if high_is_here else out
	var high_fill := fills[0] if high_is_here else fills[1]
	var face_color := _face_color(high_fill, -to_high)
	var bands: Array[Dictionary] = [
		{"width": to_high * CLIFF_FACE_WIDTH, "from": face_color, "to": high_fill}
	]
	# Weighed by how straight the light falls, so the shadow fades out round a corner.
	var fall := (-to_high).normalized().dot(MapLight.DIRECTION)
	if fall > 0.0:
		var shadow := Color(0, 0, 0, SHADOW_DARKEN * fall)
		bands.append({"width": -to_high * SHADOW_WIDTH, "from": shadow, "to": Color(shadow, 0)})
	return bands


## The high land's colour on a face turned toward normal: lighter toward MapLight.
static func _face_color(high_fill: Color, normal: Vector2) -> Color:
	var turn := MapLight.facing(normal) * 2.0 - 1.0
	if turn > 0.0:
		return high_fill.lightened(turn * FACE_SHADE)
	return high_fill.darkened(-turn * FACE_SHADE)


## A band of the line's shape, from the line out by width.
static func _band(
	canvas: CanvasItem, line: PackedVector2Array, width: Vector2, color: Color
) -> void:
	_fading_band(canvas, line, width, color, color)


## A band of the line's shape, from the line in colour from out by width in colour to.
static func _fading_band(
	canvas: CanvasItem, line: PackedVector2Array, width: Vector2, from: Color, to: Color
) -> void:
	var colors := PackedColorArray([from, from, to, to])
	var edge := _shifted(line, width)
	for i: int in line.size() - 1:
		var quad := PackedVector2Array([line[i], line[i + 1], edge[i + 1], edge[i]])
		canvas.draw_primitive(quad, colors, PackedVector2Array())


## The line moved by the length of by, square to the line at each point, to by's side.
## Two sides that join round a corner have the same normal there, so their bands join.
static func _shifted(line: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var last := line.size() - 1
	var points := PackedVector2Array()
	for i: int in line.size():
		var normal := (line[mini(i + 1, last)] - line[maxi(i - 1, 0)]).orthogonal().normalized()
		points.append(line[i] + normal * by.length() * signf(normal.dot(by)))
	return points


## A triangle or quad, drawn as is: draw_primitive needs no triangulation, so a thin or
## flat one draws nothing instead of failing.
static func _triangles(canvas: CanvasItem, points: Array[Vector2], color: Color) -> void:
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	canvas.draw_primitive(PackedVector2Array(points), colors, PackedVector2Array())
