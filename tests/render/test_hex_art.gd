extends "res://tests/test_case.gd"

const HexArt := preload("res://src/render/hex_art.gd")

const SQUARE := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


## Every shape, a line too, goes into one list of triangles, so a whole layer is one call to
## the renderer. The order stays, so a glow line stays under the bands drawn after it.
func test_shapes_keep_their_drawing_order() -> void:
	var art := HexArt.new()
	var colors := PackedColorArray([Color.RED, Color.RED, Color.BLUE, Color.BLUE])
	art.draw_primitive(PackedVector2Array(SQUARE), colors, PackedVector2Array())
	art.draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(1, 0)]), Color.BLACK, 0.5)
	art.draw_colored_polygon(PackedVector2Array(SQUARE), Color.GREEN)
	assert_eq(art.points.size(), 18, "two triangles for each shape")
	assert_eq(art.colors.size(), 18)
	assert_eq(
		art.points.slice(0, 6),
		PackedVector2Array([SQUARE[0], SQUARE[1], SQUARE[2], SQUARE[0], SQUARE[2], SQUARE[3]]),
		"a quad's split"
	)
	assert_eq(art.colors[2], Color.BLUE)
	assert_eq(art.colors[6], Color.BLACK, "the line keeps its place")
	assert_eq(art.colors[12], Color.GREEN)


## A line is as wide at a corner as along its sides.
func test_a_line_turns_a_corner_at_its_full_width() -> void:
	var art := HexArt.new()
	art.draw_polyline(
		PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4)]), Color.BLACK, 2.0
	)
	var rim := {}
	for point: Vector2 in art.points:
		rim[point.snapped(Vector2(0.25, 0.25))] = true
	var wanted: Array[Vector2] = [
		Vector2(0, 1), Vector2(0, -1), Vector2(3, 1), Vector2(5, -1), Vector2(3, 4), Vector2(5, 4)
	]
	for point: Vector2 in wanted:
		assert_true(rim.has(point), "%s on the rim: %s" % [point, rim.keys()])
	assert_eq(rim.size(), wanted.size())


func test_added_art_is_moved_and_comes_last() -> void:
	var hex := HexArt.new()
	hex.draw_colored_polygon(PackedVector2Array(SQUARE), Color.GREEN)
	var land := HexArt.new()
	land.add(hex, Vector2.ZERO)
	land.add(hex, Vector2(10, 0))
	assert_eq(land.points.size(), 12)
	assert_eq(land.points[6], hex.points[0] + Vector2(10, 0))
	assert_eq(land.colors[6], Color.GREEN)
