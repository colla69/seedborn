extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## The sides of a hex, as HexBoard.border_sides numbers them.
const UPPER_RIGHT := 0
const RIGHT := 1
const LOWER_RIGHT := 2
const LEFT := 4
const UPPER_LEFT := 5

## The widest number a hex can show: "9.9k" has the most characters, "999" none narrower.
const WIDEST_NUMBERS: Array[int] = [999, 9999, 9900, 8800, 10000]


func test_short_number_is_plain_below_a_thousand_then_rounds_down_to_thousands() -> void:
	assert_eq(HexBoard.short_number(0), "0")
	assert_eq(HexBoard.short_number(950), "950")
	assert_eq(HexBoard.short_number(999), "999")
	assert_eq(HexBoard.short_number(1000), "1k")
	assert_eq(HexBoard.short_number(1099), "1k", "rounds down and drops .0")
	assert_eq(HexBoard.short_number(8200), "8.2k")
	assert_eq(HexBoard.short_number(8299), "8.2k", "rounds down")
	assert_eq(HexBoard.short_number(9999), "9.9k", "never shows more than there is")
	assert_eq(HexBoard.short_number(10000), "10k")
	assert_eq(HexBoard.short_number(99999), "99k")


## On a 720 px wide board, every number fits inside a full circle, and in a shared
## region it fits its half of the hex, so the two numbers never overlap.
func test_the_widest_number_fits_a_full_circle_and_half_a_shared_hex() -> void:
	# The whole 64-column map draws small until the zoom issue; zoomed in, a hex is as big
	# as on the old map of 6.5 hex widths across a 720 px screen.
	var radius := 720.0 / (6.5 * sqrt(3.0))
	var font := ThemeDB.fallback_font
	var circle := 2.0 * radius * HexBoard.MAX_CIRCLE
	var half_hex := 2.0 * HexBoard.SHARED_SHIFT * radius
	for number: int in WIDEST_NUMBERS:
		var text := HexBoard.short_number(number)
		var width := (
			font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HexBoard.NUMBER_SIZE).x
		)
		assert_true(width < circle, "%s is %.0f px, the circle %.0f" % [text, width, circle])
		assert_true(width < half_hex, "%s is %.0f px, half a hex %.0f" % [text, width, half_hex])


## Every side of every hex looks across to one of its neighbours, or to the map's rim,
## so the edge lines follow the same hexes the game counts as neighbours.
func test_each_side_looks_across_to_a_neighbour_or_the_rim() -> void:
	for id: int in RegionMap.columns * RegionMap.rows:
		var across: Array[int] = []
		for side: int in 6:
			var other := MapPlane.neighbour_across(id, side)
			if other >= 0:
				across.append(other)
		across.sort()
		# A pole hex's neighbour half way round lies over the pole, past the rim.
		var half_way := floori(RegionMap.columns / 2.0)
		var expected := RegionMap.neighbors_of(id).filter(
			func(other: int) -> bool: return absi(other - id) != half_way
		)
		assert_eq(across, expected, "hex %d" % id)


func test_an_edge_is_drawn_only_between_two_biomes() -> void:
	var biomes := {}
	for id: int in RegionMap.columns * RegionMap.rows:
		biomes[id] = "plains"
	# Hex 1 sits right of hex 0. The first hex of the odd row below sits at hex 0's lower right.
	var below := RegionMap.columns
	biomes[below] = "open_sea"
	var board := _board_with(biomes)
	assert_true(not board.border_sides(0).has(RIGHT), "plains next to plains")
	assert_true(not board.border_sides(1).has(LEFT), "plains next to plains, seen from hex 1")
	assert_true(board.border_sides(0).has(LOWER_RIGHT), "plains next to sea")
	assert_true(not board.border_sides(below).has(UPPER_LEFT), "a side is drawn once, by hex 0")
	assert_true(board.border_sides(0).has(UPPER_RIGHT), "the map's top rim")
	board.free()


func test_the_texture_offsets_follow_the_seed() -> void:
	var offsets := HexBoard.biome_offsets(42)
	assert_eq(offsets.size(), HexBoard.BIOME_COLORS.size() + 1, "one per biome and the rest")
	assert_eq(HexBoard.biome_offsets(42), offsets, "the same seed, the same offsets")
	assert_true(HexBoard.biome_offsets(43) != offsets, "another seed, other offsets")


## The selected hex lifts off the map on its own layer: the board draws no selection
## outline under it, and the layer draws it at LIFT_SCALE once the lift is done.
func test_the_selected_hex_lifts_and_has_no_outline() -> void:
	var board: Control = HexBoard.new()
	var constants: Dictionary = (HexBoard as GDScript).get_script_constant_map()
	assert_true(not constants.has("SELECTED_COLOR"), "no selection outline color")
	board.show_selection(7)
	assert_eq(board.lift, 1.0, "outside the tree the lift is done at once")
	assert_eq(board.lifted_region(), 7)
	assert_eq(board.lifted_scale(), HexBoard.LIFT_SCALE)
	board.free()


func test_with_no_selection_nothing_lifts() -> void:
	var board: Control = HexBoard.new()
	assert_eq(board.lifted_region(), -1, "nothing selected at the start")
	board.show_selection(7)
	board.show_selection(-1)
	assert_eq(board.lifted_region(), -1, "nothing selected after a clear")
	board.free()


## The shadow is LIFT_SHADOW_LAYERS hexes, the widest first and the last as big as the
## lifted hex, each with an equal share of the shadow's alpha. Nothing lifted, no shadow.
func test_the_shadow_is_layered_hexes_only_under_a_lifted_hex() -> void:
	var board: Control = HexBoard.new()
	board.size = Vector2(720, 1000)
	assert_eq(board.lift_shadow_shapes().size(), 0, "no shadow with nothing selected")
	board.show_selection(7)
	var shapes: Array[PackedVector2Array] = board.lift_shadow_shapes()
	assert_eq(shapes.size(), HexBoard.LIFT_SHADOW_LAYERS)
	var center: Vector2 = board.center_of(7) + HexBoard.LIFT_SHADOW_OFFSET
	var last_reach := INF
	for shape: PackedVector2Array in shapes:
		assert_eq(shape.size(), 6, "a hex")
		var reach := center.distance_to(shape[0])
		assert_true(reach < last_reach, "the widest first")
		last_reach = reach
	var radius: float = board.call("_radius")
	assert_true(is_equal_approx(last_reach, radius * HexBoard.LIFT_SCALE), "the last fits the hex")
	var alpha := HexBoard.LIFT_SHADOW_COLOR.a / HexBoard.LIFT_SHADOW_LAYERS
	assert_true(is_equal_approx(board.lift_shadow_color().a, alpha), "an equal share")
	board.show_selection(-1)
	assert_eq(board.lift_shadow_shapes().size(), 0, "no shadow after a clear")
	board.free()


## The lift grows the hex around its own center, so it stays in place.
func test_the_lift_scales_around_the_hex_center() -> void:
	var board: Control = HexBoard.new()
	board.size = Vector2(720, 1000)
	board.show_selection(7)
	var lifted: Transform2D = board.lift_transform()
	var center: Vector2 = board.center_of(7)
	assert_true((lifted * center).is_equal_approx(center), "the center stays")
	var above := center + Vector2(0, -10)
	var grown := center + Vector2(0, -10 * HexBoard.LIFT_SCALE)
	assert_true((lifted * above).is_equal_approx(grown), "a point moves out by LIFT_SCALE")
	board.free()


func _board_with(biomes: Dictionary) -> Control:
	var map := RegionMap.new()
	for id: int in biomes:
		map.regions.append({"id": id, "biome": biomes[id]})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	return board


func test_the_zoom_stays_within_its_range() -> void:
	# On the game's map: on the small test map the farthest zoom is the nearest.
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var board := _sized_board(Vector2(672, 700))
	board.zoom_to(1000.0, Vector2(336, 350))
	assert_eq(board.zoom_radius, HexBoard.ZOOM_MAX_RADIUS)
	board.zoom_to(0.01, Vector2(336, 350))
	assert_eq(board.zoom_radius, board.min_radius())
	var map_width: float = MapPlane.map_width() * board.zoom_radius
	var map_height: float = MapPlane.sheet_height() * board.zoom_radius
	var fits_one := is_equal_approx(map_width, 672.0) or is_equal_approx(map_height, 700.0)
	assert_true(fits_one, "the map is %d × %d px" % [map_width, map_height])
	assert_true(map_width >= 671.9 and map_height >= 699.9, "and covers the board")
	board.free()
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)


func test_far_out_the_detail_is_off() -> void:
	# On the game's map: the small test map is too narrow to zoom out that far.
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var board := _sized_board(Vector2(672, 700))
	assert_true(board.detailed(), "close up the board draws every detail")
	var below := HexBoard.DETAIL_RADIUS * (1.0 - HexBoard.DETAIL_BAND) - 1.0
	board.zoom_to(below, Vector2(336, 350))
	assert_true(not board.detailed(), "far out the board drops the detail")
	var fills_material: Material = board.get_child(0).material
	board.zoom_to(HexBoard.DETAIL_RADIUS, Vector2(336, 350))
	assert_true(board.detailed(), "from DETAIL_RADIUS on the detail is back")
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	assert_eq(fills_material, null, "below the band the fills go without the texture")
	board.free()


## The texture sits on the land: zooming moves its pattern with the hexes, never across them.
func test_the_texture_pattern_stays_on_its_hex_when_zooming() -> void:
	var board := _sized_board(Vector2(672, 700))
	board.zoom_to(HexBoard.DETAIL_RADIUS * 1.5, Vector2(336, 350))
	var hex := 7
	var before := _pattern_position(board, board.center_of(hex))
	# East of the center, so the view moves east and does not cross the plane's wrap.
	board.zoom_to(HexBoard.ZOOM_MAX_RADIUS, Vector2(500, 500))
	var after := _pattern_position(board, board.center_of(hex))
	assert_true(before.distance_to(after) < 0.001, "the pattern moved %s to %s" % [before, after])
	board.free()


## Where the biome shader lays out the pattern for a point on the board: the fills draw
## in hex radii around the anchor.
func _pattern_position(board: Control, point: Vector2) -> Vector2:
	var fills: Node2D = board.get_child(0)
	var tiles: ShaderMaterial = fills.material
	var anchor: Vector2 = tiles.get_shader_parameter("anchor")
	return fills.transform.affine_inverse() * point + anchor


## The detail fades in with the zoom, over the band around DETAIL_RADIUS, with no step.
func test_the_detail_fades_in_over_a_band_of_zoom() -> void:
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var board := _sized_board(Vector2(672, 700))
	var at := Vector2(336, 350)
	var low := HexBoard.DETAIL_RADIUS * (1.0 - HexBoard.DETAIL_BAND)
	var high := HexBoard.DETAIL_RADIUS * (1.0 + HexBoard.DETAIL_BAND)
	board.zoom_to(low - 1.0, at)
	assert_eq(board.detail_alpha(), 0.0, "below the band")
	board.zoom_to(high + 1.0, at)
	assert_eq(board.detail_alpha(), 1.0, "above the band")
	var last := 0.0
	for step: int in range(1, 10):
		board.zoom_to(lerpf(low, high, step / 10.0), at)
		var alpha: float = board.detail_alpha()
		assert_true(alpha > last and alpha < 1.0, "inside the band it grows: %f" % alpha)
		last = alpha
	var fills: Node2D = board.get_child(0)
	assert_true(fills.material != null, "inside the band the texture shows in part")
	var texture: float = fills.material.get_shader_parameter("detail")
	assert_eq(texture, last, "as strong as the detail")
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	board.free()


func test_panning_east_past_the_last_column_shows_column_zero() -> void:
	var board := _sized_board(Vector2(672, 700))
	var middle := board.size / 2.0
	var last := RegionMap.columns * 2 - 1
	board.focus(last)
	assert_eq(board.region_at(middle), last)
	board.pan(Vector2(-sqrt(3.0) * board.zoom_radius, 0))
	assert_eq(board.region_at(middle), RegionMap.columns * 2 - RegionMap.columns)
	board.free()


## Across the north pole, above column 1 lie row 0's hexes half way round the planet. The
## extra half hex east puts the board's center on one of them, not between two.
func test_panning_north_past_row_zero_shows_row_zero_half_round_then_flips() -> void:
	var board := _sized_board(Vector2(672, 700))
	var middle := board.size / 2.0
	board.focus(1)
	assert_true(not board.is_flipped(), "the map itself is north up")
	board.pan(Vector2(-sqrt(3.0) / 2.0, 1.5) * board.zoom_radius)
	assert_eq(board.region_at(middle), 1 + floori(RegionMap.columns / 2.0))
	assert_true(board.is_flipped(), "the view turned upside down")
	board.pan(Vector2(0, 1.5 * board.zoom_radius))
	var row := floori(board.region_at(middle) / float(RegionMap.columns))
	assert_eq(row, 1)
	board.free()


func test_panning_south_past_the_last_row_flips_too() -> void:
	var board := _sized_board(Vector2(672, 700))
	board.focus(RegionMap.columns * RegionMap.rows - 1)
	assert_true(not board.is_flipped(), "the map itself is north up")
	board.pan(Vector2(0, -1.5 * board.zoom_radius))
	assert_true(board.is_flipped(), "past the south pole it turns")
	board.free()


## At the farthest zoom the board shows the planet at most once across and once down: no
## region shows twice in full, on a phone and on a wide window.
func test_far_out_no_region_shows_twice_in_full() -> void:
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	for board_size: Vector2 in [Vector2(720, 1280), Vector2(2275, 1280)]:
		var board := _sized_board(board_size)
		# From the map's middle row, so the poles lie at the board's top and bottom edges:
		# past a pole the plane shows the far side, mirrored, which is not a repeat.
		board.focus(int(RegionMap.ROWS / 2.0) * RegionMap.COLUMNS)
		board.zoom_to(0.01, board_size / 2.0)
		assert_eq(board.zoom_radius, board.min_radius(), "at the farthest zoom")
		var whole := Rect2(Vector2.ZERO, board_size)
		var radius: float = board.zoom_radius
		var half := Vector2(sqrt(3.0) / 2.0, 1.0) * radius
		var seen := {}
		for hex: Dictionary in board.visible_hexes():
			var center: Vector2 = hex["center"]
			if whole.encloses(Rect2(center - half, half * 2.0)):
				assert_true(not seen.has(hex["id"]), "%s shows %d twice" % [board_size, hex["id"]])
				seen[hex["id"]] = true
		board.free()
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)


func test_a_hex_on_a_flipped_view_is_found_where_it_is_drawn() -> void:
	var board := _sized_board(Vector2(672, 700))
	board.focus(3)
	board.pan(Vector2(0, 3.0 * board.zoom_radius))
	var id: int = board.region_at(board.size / 2.0)
	assert_true(id >= 0, "a hex in the middle")
	var center: Vector2 = board.center_of(id)
	assert_true(Rect2(Vector2.ZERO, board.size).has_point(center), "drawn on the board")
	assert_eq(board.region_at(center), id)
	board.free()


## Across each drawn side of a hex lies the hex the map puts across that side, also on a
## flipped view, where the copies are upside down.
func test_on_a_flipped_view_each_side_faces_its_map_neighbour() -> void:
	var board := _sized_board(Vector2(672, 700))
	board.focus(3)
	board.pan(Vector2(0, 3.0 * board.zoom_radius))
	assert_true(board.is_flipped(), "flipped past the pole")
	var on_board := Rect2(Vector2.ZERO, board.size)
	var checked := 0
	for hex: Dictionary in board.visible_hexes():
		var id: int = hex["id"]
		var center: Vector2 = hex["center"]
		var outline := MapPlane.corners(center, board.zoom_radius)
		for side: int in MapPlane.SIDE_NEIGHBOURS.size():
			var neighbour := MapPlane.neighbour_across(id, side)
			var drawn: int = board.drawn_side(side, center)
			var middle := (outline[drawn] + outline[drawn + 1]) / 2.0
			var across := center + (middle - center) * 2.0
			if neighbour < 0 or not on_board.has_point(center) or not on_board.has_point(across):
				continue
			assert_eq(board.region_at(across), neighbour)
			checked += 1
	assert_true(checked > 0, "some sides were checked")
	board.free()


func test_close_up_fewer_than_sixty_hexes_are_drawn_on_a_phone() -> void:
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	# At most the board's size on a 720×1280 phone: the width less the margins, and the
	# height under the top bar.
	var board := _sized_board(Vector2(672, 900))
	board.focus(RegionMap.columns * 20 + 30)
	var drawn: int = board.visible_hexes().size()
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	assert_true(drawn < 60, "%d hexes drawn" % drawn)
	board.free()


func _sized_board(board_size: Vector2) -> Control:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = board_size
	return board
