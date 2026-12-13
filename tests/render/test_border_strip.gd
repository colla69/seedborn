extends "res://tests/test_case.gd"

const BiomeBorders := preload("res://src/render/biome_borders.gd")
const BorderStrip := preload("res://src/render/border_strip.gd")
const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const MAX_TURN := 20.0


## Every border at seed 42 is a smooth curve: two segments in a row never turn by more
## than MAX_TURN degrees, also where two borders meet at a corner and round it. Sheet 1
## shows the map upside down, with each side drawn as its mirrored side.
func test_the_borders_bend_smoothly_also_round_a_corner() -> void:
	var board := _board(42)
	for sheet: int in [0, 1]:
		_assert_smooth_sheet(board, sheet)
	board.free()


func _assert_smooth_sheet(board: HexBoard, sheet: int) -> void:
	var corners := {}
	var lines := 0
	for id: int in RegionMap.columns * RegionMap.rows:
		var center := board._to_board(MapPlane.sheet_point(sheet, MapPlane.hex_center(id)))
		var outline := MapPlane.corners(center, board.zoom_radius)
		for side: int in board.border_sides(id):
			if MapPlane.neighbour_across(id, side) < 0:
				continue
			var line := board.border_line(id, side, board.drawn_side(side, center), outline)
			lines += 1
			_assert_smooth(line, "hex %d side %d" % [id, side])
			for end: Vector2 in [line[0], line[line.size() - 1]]:
				var key := _corner_key(board, end)
				corners[key] = corners.get(key, []) + [line]
	var rounded := 0
	for key: Vector2i in corners:
		var meeting: Array = corners[key]
		if meeting.size() != 2:
			continue
		rounded += 1
		var into := _toward(meeting[0], key, board, true)
		var out_of := _toward(meeting[1], key, board, false)
		# A copy across the map's seam lies one map width away: move it onto the corner.
		var shift := into[into.size() - 1] - out_of[0]
		var joined := into.duplicate()
		for point: Vector2 in out_of.slice(1):
			joined.append(point + shift)
		_assert_smooth(joined, "sheet %d, round the corner at %s" % [sheet, key])
	assert_true(lines > 50, "%d borders walked on sheet %d" % [lines, sheet])
	assert_true(rounded > 20, "%d rounded corners walked on sheet %d" % [rounded, sheet])


## The map's rim gets no line: drawing a rim side outside a draw call would log an error,
## and test.sh fails on any error logged.
func test_a_side_at_the_maps_rim_draws_nothing() -> void:
	var board := _board(42)
	var center := board._to_board(MapPlane.hex_center(0))
	assert_eq(MapPlane.neighbour_across(0, 0), -1, "side 0 of hex 0 is on the rim")
	board._draw_border(0, 0, 0, MapPlane.corners(center, board.zoom_radius))
	board.free()


## The light comes from the top left: a highland casts a shadow onto low land to its
## bottom right, and none onto low land to its top left.
func test_a_cliff_casts_a_shadow_only_away_from_the_light() -> void:
	var biomes := PackedStringArray(["highlands", "plains"])
	var fills := PackedColorArray([Color("85745a"), Color("5f8f4c")])
	var bottom_right := BorderStrip.cliff_bands(Vector2(1, 1), biomes, fills)
	var top_left := BorderStrip.cliff_bands(Vector2(-1, -1), biomes, fills)
	assert_eq(bottom_right.size(), 2, "the face and a shadow")
	assert_true(bottom_right[1].width.dot(Vector2(1, 1)) > 0.0, "the shadow lies on the low side")
	assert_true(bottom_right[1].from.a > 0.0, "the shadow is darkest at the line")
	assert_eq(bottom_right[1].to.a, 0.0, "the shadow fades to nothing")
	assert_eq(top_left.size(), 1, "only the face")


## The face is lighter than the high land where it turns to the light, darker where it
## turns away, and fades into the high land.
func test_a_cliff_face_is_lit_toward_the_light() -> void:
	var biomes := PackedStringArray(["highlands", "plains"])
	var high := Color("85745a")
	var fills := PackedColorArray([high, Color("5f8f4c")])
	var lit: Dictionary = BorderStrip.cliff_bands(Vector2(-1, -1), biomes, fills)[0]
	var dark: Dictionary = BorderStrip.cliff_bands(Vector2(1, 1), biomes, fills)[0]
	assert_true(lit.from.get_luminance() > high.get_luminance(), "lit face is lighter")
	assert_true(dark.from.get_luminance() < high.get_luminance(), "turned-away face is darker")
	assert_eq(lit.to, high, "the face fades into the high land")
	assert_true(lit.width.dot(Vector2(-1, -1)) < 0.0, "the face lies on the high side")


## A cliff draws no line: no draw_polyline call in _draw_cliff().
func test_a_cliff_draws_no_polyline() -> void:
	var source: String = (BorderStrip as GDScript).source_code
	var start: int = source.find("static func _draw_cliff(")
	var end: int = source.find("\nstatic func ", start + 1)
	assert_true(start >= 0, "_draw_cliff() found")
	assert_true(not source.substr(start, end - start).contains("draw_polyline"), "no polyline")


## The sand fades from coast_color() at the waterline into the land's own fill, so it has
## no hard inner edge, whichever side of the border the land is on.
func test_the_sand_fades_into_the_lands_fill() -> void:
	var fills := PackedColorArray([Color("4a8f3c"), Color("1d5a8a")])
	for flipped: bool in [false, true]:
		var biomes := PackedStringArray(["plains", "open_sea"])
		var land_fills := fills.duplicate()
		if flipped:
			biomes.reverse()
			land_fills.reverse()
		var bands := BorderStrip.coast_bands(_line(), Vector2(0, 10), biomes, land_fills)
		var sand: BorderStrip.Band = bands[0]
		assert_eq(sand.from, BiomeBorders.coast_color("plains"), "sand at the waterline")
		assert_eq(sand.to, fills[0], "sand at its inner edge, flipped %s" % flipped)


## Each foam line fades from its middle to nothing at both edges: the near one at
## FOAM_COLOR, the far one at FAR_FOAM_ALPHA.
func test_the_foam_lines_are_soft() -> void:
	var biomes := PackedStringArray(["plains", "open_sea"])
	var fills := PackedColorArray([Color.GREEN, Color.BLUE])
	var bands := BorderStrip.coast_bands(_line(), Vector2(0, 10), biomes, fills)
	assert_eq(bands.size(), 5, "sand and two halves of each foam line")
	for i: int in range(1, 5):
		var band: BorderStrip.Band = bands[i]
		var alpha := BorderStrip.FOAM_COLOR.a if i < 3 else BorderStrip.FAR_FOAM_ALPHA
		assert_true(is_equal_approx(band.from.a, alpha), "foam band %d in its middle" % i)
		assert_eq(band.to.a, 0.0, "foam band %d at its edge" % i)


## No hard stroke is left on a coast: _draw_coast() and the helpers it calls draw no
## polyline. A canvas cannot record its draw calls, so the test reads the source.
func test_the_coast_draws_no_polyline() -> void:
	var source := (BorderStrip as Script).source_code
	var start := source.find("static func _draw_coast(")
	var end := source.find("## Two waters")
	assert_true(start > 0 and end > start, "the coast's code is found")
	assert_true(not source.substr(start, end - start).contains("draw_polyline"), "no polyline")


func _line() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(5, 1), Vector2(10, 0)])


func _board(world_seed: int) -> HexBoard:
	var game: RefCounted = GameState.new_game(world_seed, false)
	var board: HexBoard = HexBoard.new()
	board.setup(game.region_map, world_seed)
	board.size = Vector2(720, 1280)
	return board


## The corner on the map, the same for the copies east and west of the map's seam.
func _corner_key(board: HexBoard, point: Vector2) -> Vector2i:
	var spot := MapPlane.map_spot(board._to_plane(point))
	var width := roundi(MapPlane.map_width() * 100.0)
	return Vector2i(roundi(spot.x * 100.0) % width, roundi(spot.y * 100.0))


## The line walked so it ends at the corner key, with into, or starts there, without.
func _toward(
	line: PackedVector2Array, key: Vector2i, board: HexBoard, into: bool
) -> PackedVector2Array:
	var ends_there := _corner_key(board, line[line.size() - 1]) == key
	var walked := line.duplicate()
	if ends_there != into:
		walked.reverse()
	return walked


func _assert_smooth(line: PackedVector2Array, label: String) -> void:
	for i: int in range(1, line.size() - 1):
		var turn := rad_to_deg(absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])))
		if turn > MAX_TURN:
			assert_true(false, "%s turns %.1f° at point %d" % [label, turn, i])
			return
