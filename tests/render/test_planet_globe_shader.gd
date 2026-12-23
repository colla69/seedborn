extends "res://tests/test_case.gd"

## The headless tests cannot draw, so these read the shader's code.

const MapPlane := preload("res://src/game/map_plane.gd")
const PLANET_GLOBE := preload("res://src/render/planet_globe.gdshader")


## The globe's colour read the one-pixel-per-hex map through a linear filter, so zoomed
## out each hex smeared into the next (issue #508).
func test_the_colour_reads_single_hexes_not_the_smoothed_map() -> void:
	var fragment := _body("void fragment(")
	assert_true(not fragment.contains("map_at("), "fragment() does not read the smoothed map")
	assert_true(fragment.contains("painted("), "fragment() takes its colour from painted()")
	assert_true(_body("vec4 painted(").contains("texelFetch("), "painted() reads single hexes")


func test_the_shader_lays_hexes_out_as_the_map_plane() -> void:
	var first := MapPlane.hex_point(0, 0)
	var second := MapPlane.hex_point(0, 1)
	assert_true(absf(_constant("FIRST_ROW") - first.y) < 0.0001, "row 0 lies as in hex_point")
	assert_true(
		absf(_constant("ROW_STEP") - (second.y - first.y)) < 0.0001, "rows step as in hex_point"
	)


## Comparing every pair of hexes in every pixel took the globe from over 11 to about 2 frames
## per second on CI, and its web test ran out of time (pull request #537).
func test_a_pixel_away_from_borders_compares_no_pairs_of_hexes() -> void:
	var strongest := _body("vec3 strongest(")
	var early := strongest.find("if (!mixed) {\n\t\treturn only;")
	assert_true(early != -1, "strongest() returns early when all hexes share a colour")
	assert_true(early < strongest.find("int j"), "it does so before it compares the pairs")
	var painted := _body("vec4 painted(")
	for side: String in ["if (land < 1.0) {\n\t\twater =", "if (land > 0.0) {\n\t\tground ="]:
		assert_true(painted.contains(side + " strongest("), "painted() skips the side not shown")


func _body(signature: String) -> String:
	var code := PLANET_GLOBE.code
	var start := code.find(signature)
	assert_true(start != -1, "the shader has %s" % signature)
	if start == -1:
		return ""
	return code.substr(start, code.find("\n}", start) - start)


func _constant(constant_name: String) -> float:
	var pattern := RegEx.create_from_string("const float %s = ([0-9.]+);" % constant_name)
	var found := pattern.search(PLANET_GLOBE.code)
	assert_true(found != null, "the shader names %s" % constant_name)
	return found.get_string(1).to_float() if found != null else 0.0
