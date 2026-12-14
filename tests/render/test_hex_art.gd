extends "res://tests/test_case.gd"

const HexArt := preload("res://src/render/hex_art.gd")

const SQUARE := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


## Triangles in a row go into one run; a line between them keeps its place, so a glow
## line stays under the bands drawn after it.
func test_shapes_keep_their_drawing_order() -> void:
	var art := HexArt.new()
	var colors := PackedColorArray([Color.RED, Color.RED, Color.BLUE, Color.BLUE])
	art.draw_primitive(PackedVector2Array(SQUARE), colors, PackedVector2Array())
	art.draw_colored_polygon(PackedVector2Array(SQUARE), Color.WHITE)
	art.draw_polyline(PackedVector2Array(SQUARE), Color.BLACK, 0.03)
	art.draw_colored_polygon(PackedVector2Array(SQUARE), Color.GREEN)
	assert_eq(art._parts.size(), 3)
	var first := art._parts[0] as HexArt.Triangles
	assert_eq(first.points.size(), 8, "both squares")
	assert_eq(first.indices.size(), 12, "two triangles each")
	assert_eq(first.indices.slice(0, 6), PackedInt32Array([0, 1, 2, 0, 2, 3]), "a quad's split")
	assert_eq(first.colors[2], Color.BLUE)
	assert_true(art._parts[1] is HexArt.Line)
	assert_eq((art._parts[2] as HexArt.Triangles).colors[0], Color.GREEN)
