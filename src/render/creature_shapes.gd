## Triangles with a colour at each corner, gathered for one draw call: the creature's soft
## light, its glows and its brush marks are all vertex colours on polygons, since Godot
## has no SVG filters and the web build's gl_compatibility renderer has no cheap blur.
##
##   var shapes := CreatureShapes.new()
##   shapes.add_disc(Vector2(10, 10), 6.0, Color.WHITE, Color(1, 1, 1, 0))
##   shapes.draw_on(self)
extends RefCounted

## The corners of a circle.
const DISC_STEPS := 24

var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


## Adds the outline as a filled polygon with a colour at each point.
func add_polygon(outline: PackedVector2Array, outline_colors: PackedColorArray) -> void:
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		# An outline that crosses itself cannot be split into ears: a fan still fills it.
		for i: int in range(1, outline.size() - 1):
			triangles.append_array([0, i, i + 1])
	_add(outline, outline_colors, triangles)


## Adds a circle that fades from inner at the centre to outer at the edge.
func add_disc(centre: Vector2, radius: float, inner: Color, outer: Color) -> void:
	var ring := PackedVector2Array()
	for i: int in DISC_STEPS:
		ring.append(centre + Vector2.from_angle(TAU * i / DISC_STEPS) * radius)
	add_fan(centre, inner, ring, outer)


## Adds triangles from centre to each pair of neighbours on the closed ring.
func add_fan(centre: Vector2, inner: Color, ring: PackedVector2Array, outer: Color) -> void:
	var fan_points := PackedVector2Array([centre])
	fan_points.append_array(ring)
	var fan_colors := PackedColorArray([inner])
	var fan_indices := PackedInt32Array()
	for i: int in ring.size():
		fan_colors.append(outer)
		fan_indices.append_array([0, 1 + i, 1 + (i + 1) % ring.size()])
	_add(fan_points, fan_colors, fan_indices)


## Adds the band between two closed rings of the same size, such as a rim of light along
## an outline.
func add_band(
	outer: PackedVector2Array,
	outer_colors: PackedColorArray,
	inner: PackedVector2Array,
	inner_colors: PackedColorArray
) -> void:
	var count := outer.size()
	var band_points := outer.duplicate()
	band_points.append_array(inner)
	var band_colors := outer_colors.duplicate()
	band_colors.append_array(inner_colors)
	var band_indices := PackedInt32Array()
	for i: int in count:
		var next := (i + 1) % count
		band_indices.append_array([i, next, count + i, next, count + next, count + i])
	_add(band_points, band_colors, band_indices)


## Adds a line of width along path, with mitred corners and no caps.
func add_stroke(path: PackedVector2Array, color: Color, width: float) -> void:
	var count := path.size()
	if count < 2:
		return
	var stroke_points := PackedVector2Array()
	var stroke_colors := PackedColorArray()
	var stroke_indices := PackedInt32Array()
	for i: int in count:
		var before := path[maxi(i - 1, 0)]
		var after := path[mini(i + 1, count - 1)]
		var normal := (after - before).normalized().orthogonal()
		stroke_points.append_array([path[i] + normal * width / 2, path[i] - normal * width / 2])
		stroke_colors.append_array([color, color])
		if i > 0:
			var at := 2 * i
			stroke_indices.append_array([at - 2, at - 1, at, at - 1, at + 1, at])
	_add(stroke_points, stroke_colors, stroke_indices)


## Adds every triangle of other, in its order, after these.
func add_shapes(other: RefCounted) -> void:
	_add(other.points, other.colors, other.indices)


## The shapes moved by offset.
func moved(offset: Vector2) -> RefCounted:
	var copy := new()
	copy._add(Transform2D(0.0, offset) * points, colors, indices)
	return copy


## Draws every triangle on item in one call.
func draw_on(item: CanvasItem) -> void:
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(
		item.get_canvas_item(), indices, points, colors
	)


func _add(
	new_points: PackedVector2Array, new_colors: PackedColorArray, new_indices: PackedInt32Array
) -> void:
	var start := points.size()
	points.append_array(new_points)
	colors.append_array(new_colors)
	for index: int in new_indices:
		indices.append(start + index)
