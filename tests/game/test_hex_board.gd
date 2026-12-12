extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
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
	for id: int in RegionMap.COLUMNS * RegionMap.ROWS:
		var across: Array[int] = []
		for side: int in 6:
			var other := HexBoard.neighbour_across(id, side)
			if other >= 0:
				across.append(other)
		across.sort()
		# A pole hex's neighbour half way round lies over the pole, past the rim.
		var half_way := floori(RegionMap.COLUMNS / 2.0)
		var expected := RegionMap.neighbors_of(id).filter(
			func(other: int) -> bool: return absi(other - id) != half_way
		)
		assert_eq(across, expected, "hex %d" % id)


func test_an_edge_is_drawn_only_between_two_biomes() -> void:
	var biomes := {}
	for id: int in RegionMap.COLUMNS * RegionMap.ROWS:
		biomes[id] = "plains"
	# Hex 1 sits right of hex 0. The first hex of the odd row below sits at hex 0's lower right.
	var below := RegionMap.COLUMNS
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
	board.show_selection(7, [] as Array[int])
	assert_eq(board.lift, 1.0, "outside the tree the lift is done at once")
	assert_eq(board.lifted_region(), 7)
	assert_eq(board.lifted_scale(), HexBoard.LIFT_SCALE)
	board.free()


func test_with_no_selection_nothing_lifts() -> void:
	var board: Control = HexBoard.new()
	assert_eq(board.lifted_region(), -1, "nothing selected at the start")
	board.show_selection(7, [] as Array[int])
	board.show_selection(-1, [] as Array[int])
	assert_eq(board.lifted_region(), -1, "nothing selected after a clear")
	board.free()


## The shadow is LIFT_SHADOW_LAYERS hexes, the widest first and the last as big as the
## lifted hex, each with an equal share of the shadow's alpha. Nothing lifted, no shadow.
func test_the_shadow_is_layered_hexes_only_under_a_lifted_hex() -> void:
	var board: Control = HexBoard.new()
	board.size = Vector2(720, 1000)
	assert_eq(board.lift_shadow_shapes().size(), 0, "no shadow with nothing selected")
	board.show_selection(7, [] as Array[int])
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
	board.show_selection(-1, [] as Array[int])
	assert_eq(board.lift_shadow_shapes().size(), 0, "no shadow after a clear")
	board.free()


## The lift grows the hex around its own center, so it stays in place.
func test_the_lift_scales_around_the_hex_center() -> void:
	var board: Control = HexBoard.new()
	board.size = Vector2(720, 1000)
	board.show_selection(7, [] as Array[int])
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
