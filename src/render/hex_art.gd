## The shapes of one hex, such as its borders or its props, built once and drawn again at
## every zoom and pan. BorderStrip and HexProps draw into it as into a canvas, in hex radii
## around the hex's centre. It keeps their shapes in the order they came, so it draws
## exactly what they drew, with one call for each run of triangles.
##
##   var art := HexArt.new()
##   HexProps.draw(art, Vector2.ZERO, 1.0, prop, biome, palettes)
##   canvas.draw_set_transform(center, 0.0, Vector2.ONE * radius)
##   art.draw_on(canvas)
extends RefCounted


## Triangles with a colour at each point, drawn in one call.
class Triangles:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


## A line as CanvasItem.draw_polyline draws it.
class Line:
	var points: PackedVector2Array
	var color: Color
	var width: float


## Triangles and Lines, in drawing order.
var _parts: Array[RefCounted] = []


## The shapes go through draw_set_transform(), which the caller sets on canvas first.
func draw_on(canvas: CanvasItem) -> void:
	var item := canvas.get_canvas_item()
	for part: RefCounted in _parts:
		if part is Line:
			var line := part as Line
			canvas.draw_polyline(line.points, line.color, line.width)
		else:
			var run := part as Triangles
			RenderingServer.canvas_item_add_triangle_array(
				item, run.indices, run.points, run.colors
			)


func is_empty() -> bool:
	return _parts.is_empty()


## As CanvasItem.draw_primitive: a triangle, or a quad split at its first point. The uvs
## are not kept: nothing that draws into a HexArt has a texture.
func draw_primitive(
	points: PackedVector2Array, colors: PackedColorArray, _uvs: PackedVector2Array
) -> void:
	var fan := PackedInt32Array([0, 1, 2])
	if points.size() == 4:
		fan.append_array([0, 2, 3])
	_add_triangles(points, colors, fan)


## As CanvasItem.draw_colored_polygon, which splits the polygon the same way. A polygon
## that cannot be split draws nothing.
func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
	var triangles := Geometry2D.triangulate_polygon(points)
	if triangles.is_empty():
		return
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	_add_triangles(points, colors, triangles)


## As CanvasItem.draw_polyline. The width is in the same units as the points, so it grows
## with the zoom.
func draw_polyline(points: PackedVector2Array, color: Color, width: float) -> void:
	var line := Line.new()
	line.points = points
	line.color = color
	line.width = width
	_parts.append(line)


func _add_triangles(
	points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	if _parts.is_empty() or not _parts[-1] is Triangles:
		_parts.append(Triangles.new())
	var run := _parts[-1] as Triangles
	var first := run.points.size()
	for index: int in indices:
		run.indices.append(first + index)
	run.points.append_array(points)
	run.colors.append_array(colors)
