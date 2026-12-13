extends "res://tests/test_case.gd"

## The headless tests cannot draw, so these read the shader's code.

const HexBoard := preload("res://src/game/hex_board.gd")
const BIOME_TILES := preload("res://src/render/biome_tiles.gdshader")

## The blend between two tones, in hex radii at HexBoard.DETAIL_RADIUS (issue #445).
const BLEND_IN_HEX_RADII := 0.15


func test_tones_blend_over_a_seventh_of_a_hex_radius() -> void:
	var blend := _constant("TONE_BLEND") * _constant("PATTERN_SIZE")
	assert_true(absf(blend - BLEND_IN_HEX_RADII) < 0.001, "the blend is %.3f hex radii" % blend)
	var blend_pixels := blend * HexBoard.DETAIL_RADIUS
	assert_true(blend_pixels >= 3.0, "the blend is %.1f px wide, not one" % blend_pixels)
	var code := BIOME_TILES.code
	var start := code.find("vec3 banded_tone(")
	var body := code.substr(start, code.find("\n}", start) - start)
	assert_true(body.contains("TONE_BLEND"), "banded_tone blends over TONE_BLEND")


## A cell pattern drew its lines from the gap between the nearest and the second nearest
## cell point. Ice Sheet showed them as a grid of cracks.
func test_no_pattern_draws_lines_along_cell_rims() -> void:
	var code := BIOME_TILES.code
	for stroke: String in ["second - nearest", "cell.y"]:
		assert_true(code.find(stroke) == -1, "the shader has no '%s'" % stroke)


func _constant(constant_name: String) -> float:
	var pattern := RegEx.create_from_string("const float %s = ([0-9.]+);" % constant_name)
	var found := pattern.search(BIOME_TILES.code)
	assert_true(found != null, "the shader names %s" % constant_name)
	return found.get_string(1).to_float() if found != null else 0.0
