## The shapes of one hex, such as its borders or its props, or of many hexes put together
## with add(). BorderStrip and HexProps draw into it as into a canvas, in hex radii around
## the hex's centre. It keeps every shape as triangles, in the order they came, and draws
## them all in one call: each call to the renderer costs far more than the triangles in it.
##
##   var art := HexArt.new()
##   HexProps.draw(art, Vector2.ZERO, 1.0, prop, biome, palettes)
##   land.add(art, center)
##   land.draw_on(canvas)
extends RefCounted

## How far a line's corner may reach, in half widths, as CanvasItem.draw_polyline limits it.
const MAX_CORNER := 3.0

## The sides of a circle, and of the ring around it.
const CIRCLE_SIDES := 32
const RING_SIDES := 24

## The triangles of a circle of radius 1.
static var _disc := _fan_of(_circle_line(CIRCLE_SIDES))

## Three points for each triangle, and the colour at each.
var points := PackedVector2Array()
var colors := PackedColorArray()


## The shapes go through draw_set_transform(), which the caller sets on canvas first.
func draw_on(canvas: CanvasItem) -> void:
	draw_on_item(canvas.get_canvas_item())


## The same, on a canvas item of the RenderingServer.
func draw_on_item(item: RID) -> void:
	if points.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(item, PackedInt32Array(), points, colors)


func is_empty() -> bool:
	return points.is_empty()


## Puts the other art's shapes, moved by at, over the ones here.
func add(other: RefCounted, at: Vector2) -> void:
	var moved: PackedVector2Array = Transform2D(0.0, at) * other.points
	points.append_array(moved)
	colors.append_array(other.colors)


## As CanvasItem.draw_primitive: a triangle, or a quad split at its first point. The uvs
## are not kept: nothing that draws into a HexArt has a texture.
func draw_primitive(
	corners: PackedVector2Array, corner_colors: PackedColorArray, _uvs: PackedVector2Array
) -> void:
	var fan := PackedInt32Array([0, 1, 2])
	if corners.size() == 4:
		fan.append_array([0, 2, 3])
	_add_triangles(corners, corner_colors, fan)


## As CanvasItem.draw_colored_polygon, which splits the polygon the same way. A polygon
## that cannot be split draws nothing.
func draw_colored_polygon(outline: PackedVector2Array, color: Color) -> void:
	_add_triangles(
		outline, _one_color(color, outline.size()), Geometry2D.triangulate_polygon(outline)
	)


## As CanvasItem.draw_circle.
func draw_circle(center: Vector2, radius: float, color: Color) -> void:
	points.append_array(Transform2D(0.0, Vector2.ONE * radius, 0.0, center) * _disc)
	colors.append_array(_one_color(color, _disc.size()))


## A circle in fill with a ring of width around its rim, as HexBoard.draw_ringed.
func draw_ringed(center: Vector2, radius: float, fill: Color, ring: Color, width: float) -> void:
	draw_circle(center, radius, fill)
	var line := Transform2D(0.0, Vector2.ONE * radius, 0.0, center) * _circle_line(RING_SIDES)
	draw_polyline(line, ring, width)


## As CanvasItem.draw_polyline, for an open line of two points or more. The width is in the
## same units as the points, so it grows with the zoom.
func draw_polyline(line: PackedVector2Array, color: Color, width: float) -> void:
	var rims := PackedVector2Array()
	var indices := PackedInt32Array()
	for index: int in line.size():
		var into := line[maxi(index, 1)] - line[maxi(index, 1) - 1]
		var next := mini(index, line.size() - 2)
		var out := line[next + 1] - line[next]
		var corner := _corner(into.normalized(), out.normalized()) * width / 2.0
		rims.append(line[index] + corner)
		rims.append(line[index] - corner)
		if index > 0:
			var last := index * 2
			indices.append_array([last - 2, last - 1, last, last - 1, last + 1, last])
	_add_triangles(rims, _one_color(color, rims.size()), indices)


## From the line to its rim where it turns from one direction into the next, for a line of
## half width 1.
func _corner(into: Vector2, out: Vector2) -> Vector2:
	var across := (into + out).normalized().orthogonal()
	if across.is_zero_approx():
		return into.orthogonal()
	return across * minf(1.0 / across.dot(into.orthogonal()), MAX_CORNER)


func _one_color(color: Color, count: int) -> PackedColorArray:
	var same := PackedColorArray()
	same.resize(count)
	same.fill(color)
	return same


func _add_triangles(
	corners: PackedVector2Array, corner_colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	for index: int in indices:
		points.append(corners[index])
		colors.append(corner_colors[index])


## The rim of a circle of radius 1, closed.
static func _circle_line(sides: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	for side: int in sides + 1:
		line.append(Vector2.from_angle(TAU * side / sides))
	return line


## The triangles of the shape inside a closed line, split at its first point.
static func _fan_of(line: PackedVector2Array) -> PackedVector2Array:
	var fan := PackedVector2Array()
	for index: int in range(1, line.size() - 2):
		fan.append_array([line[0], line[index], line[index + 1]])
	return fan
