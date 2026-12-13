## Draws the border along one side of a hex: a wobbly line from the seed, the land moved
## up to it, and the look BiomeBorders.kind() picks for the two biomes.
##   BorderStrip.draw(canvas, seed, id, side, [corner_a, corner_b], center, biomes, fills)
## All widths are in hex radii; the side's length is one radius.
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const BiomeBorders := preload("res://src/render/biome_borders.gd")
const MapLight := preload("res://src/render/map_light.gd")

## The points between the corners, each pushed sideways by at most WOBBLE.
const INNER_POINTS := 6
const WOBBLE := 0.12
## The draws' resolution: an offset is one of 2 × STEPS + 1 values from -WOBBLE to WOBBLE.
const STEPS := 1000

const COAST_WIDTH := 0.18
const FOAM_WIDTH := 0.04
const FOAM_COLOR := Color(1, 1, 1, 0.8)
const FADE_WIDTH := 0.25
const RIM_WIDTH := 0.12
const RIM_COLOR := Color("221c1a")
const GLOW_WIDTH := 0.03
const GLOW_COLOR := Color("ff8c1a", 0.5)
const SHADOW_WIDTH := 0.15
const SHADOW_DARKEN := 0.3
const LIGHT_WIDTH := 0.04
const LIGHT_COLOR := Color("fff6e0")
const TOOTH_DEPTH := 0.1
const TOOTH_BASE := 0.09
const MIN_TEETH := 4
const MAX_TEETH := 6


## The border of one hex side. biomes and fills hold the hex at center first and the hex
## across second: their biome ids and their base colours.
static func draw(
	canvas: CanvasItem,
	world_seed: int,
	region_id: int,
	side: int,
	ends: PackedVector2Array,
	center: Vector2,
	biomes: PackedStringArray,
	fills: PackedColorArray
) -> void:
	var line := wobble(world_seed, region_id, side, ends[0], ends[1])
	var out := ((ends[0] + ends[1]) / 2.0 - center).normalized()
	var radius := ends[0].distance_to(ends[1])
	_fill_bulges(canvas, line, ends, out, fills)
	var a := biomes[0]
	var b := biomes[1]
	match BiomeBorders.kind(a, b):
		BiomeBorders.COAST:
			_draw_coast(canvas, line, out * radius, biomes)
		BiomeBorders.WATER_FADE:
			_draw_fade(canvas, line, out * radius, fills)
		BiomeBorders.HOT_RIM:
			_draw_hot_rim(canvas, line, out * radius, biomes)
		BiomeBorders.CLIFF:
			_draw_cliff(canvas, line, out * radius, biomes, fills)
		BiomeBorders.BLEND:
			var counts := teeth_counts(world_seed, region_id, side)
			var here := BiomeBorders.material_color(a)
			var across := BiomeBorders.material_color(b)
			_draw_teeth(canvas, line, out * radius, here, 0.25, counts[0])
			_draw_teeth(canvas, line, -out * radius, across, 0.75, counts[1])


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


## The number of teeth on each side of a blend. The teeth have their own stream, so
## their count does not follow from the wobble's draws.
static func teeth_counts(world_seed: int, region_id: int, side: int) -> Array[int]:
	var rng := SeedRng.new(SeedRng.derive(_side_seed(world_seed, region_id, side), "teeth"))
	return [rng.next_range(MIN_TEETH, MAX_TEETH), rng.next_range(MIN_TEETH, MAX_TEETH)]


## One stream per hex side, labelled by the lower region id and its side.
static func _stream(world_seed: int, region_id: int, side: int) -> SeedRng:
	return SeedRng.new(_side_seed(world_seed, region_id, side))


static func _side_seed(world_seed: int, region_id: int, side: int) -> int:
	var border := SeedRng.derive(world_seed, "border")
	return SeedRng.derive(border, "%d:%d" % [region_id, side])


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


## A coast: a sand strip on the land, a foam line on the sea.
static func _draw_coast(
	canvas: CanvasItem, line: PackedVector2Array, out: Vector2, biomes: PackedStringArray
) -> void:
	var land_is_here := BiomeBorders.height(biomes[0]) != BiomeBorders.WATER
	var to_land := -out if land_is_here else out
	var land := biomes[0] if land_is_here else biomes[1]
	_band(canvas, line, to_land * COAST_WIDTH, BiomeBorders.coast_color(land))
	var foam := _shifted(line, -to_land * FOAM_WIDTH / 2.0)
	canvas.draw_polyline(foam, FOAM_COLOR, out.length() * FOAM_WIDTH)


## Two waters: a band fading from one colour to the other, with no line.
static func _draw_fade(
	canvas: CanvasItem, line: PackedVector2Array, out: Vector2, fills: PackedColorArray
) -> void:
	var half := out * FADE_WIDTH / 2.0
	var colors := PackedColorArray([fills[0], fills[0], fills[1], fills[1]])
	for i: int in line.size() - 1:
		var quad := PackedVector2Array(
			[line[i] - half, line[i + 1] - half, line[i + 1] + half, line[i] + half]
		)
		canvas.draw_primitive(quad, colors, PackedVector2Array())


## A hot biome: a dark rim on its side with a faint glow line inside.
static func _draw_hot_rim(
	canvas: CanvasItem, line: PackedVector2Array, out: Vector2, biomes: PackedStringArray
) -> void:
	for here: int in 2:
		if not BiomeBorders.is_hot(biomes[here]):
			continue
		var inward := -out if here == 0 else out
		_band(canvas, line, inward * RIM_WIDTH, RIM_COLOR)
		var glow := _shifted(line, inward * RIM_WIDTH / 2.0)
		canvas.draw_polyline(glow, GLOW_COLOR, out.length() * GLOW_WIDTH)


## A cliff: a shadow on the low side, a line on the high side lit by MapLight.
static func _draw_cliff(
	canvas: CanvasItem,
	line: PackedVector2Array,
	out: Vector2,
	biomes: PackedStringArray,
	fills: PackedColorArray
) -> void:
	var high_is_here := BiomeBorders.high_side(biomes[0], biomes[1]) == biomes[0]
	var to_high := -out if high_is_here else out
	var low_fill := fills[1] if high_is_here else fills[0]
	_band(canvas, line, -to_high * SHADOW_WIDTH, low_fill.darkened(SHADOW_DARKEN))
	var light := Color(LIGHT_COLOR, 0.3 + 0.7 * MapLight.facing(to_high))
	var lit := _shifted(line, to_high * LIGHT_WIDTH / 2.0)
	canvas.draw_polyline(lit, light, out.length() * LIGHT_WIDTH)


## MIN_TEETH to MAX_TEETH small triangles standing on the line and pointing along into,
## so the two fringes interlock. One side's teeth sit at the gaps of the other's.
static func _draw_teeth(
	canvas: CanvasItem,
	line: PackedVector2Array,
	into: Vector2,
	color: Color,
	stagger: float,
	count: int
) -> void:
	var tangent := (line[line.size() - 1] - line[0]) * TOOTH_BASE
	for tooth: int in count:
		var along := (tooth + stagger) / count
		var base := _point_along(line, 0.1 + 0.8 * along)
		_triangles(canvas, [base - tangent, base + tangent, base + into * TOOTH_DEPTH], color)


static func _point_along(line: PackedVector2Array, along: float) -> Vector2:
	var at := along * (line.size() - 1)
	var i := mini(floori(at), line.size() - 2)
	return line[i].lerp(line[i + 1], at - i)


## A band of the line's shape, from the line out by width.
static func _band(
	canvas: CanvasItem, line: PackedVector2Array, width: Vector2, color: Color
) -> void:
	for i: int in line.size() - 1:
		_triangles(canvas, [line[i], line[i + 1], line[i + 1] + width, line[i] + width], color)


static func _shifted(line: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in line:
		points.append(point + by)
	return points


## A triangle or quad, drawn as is: draw_primitive needs no triangulation, so a thin or
## flat one draws nothing instead of failing.
static func _triangles(canvas: CanvasItem, points: Array[Vector2], color: Color) -> void:
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	canvas.draw_primitive(PackedVector2Array(points), colors, PackedVector2Array())
