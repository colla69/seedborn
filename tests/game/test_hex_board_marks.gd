## The map's marks: the colours of its circles and rings, and the rows of the Map guide.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const HexArt := preload("res://src/render/hex_art.gd")


## A coming event has one line around its whole area: a side between two warned hexes
## gets none. A line around each hex covered the planet when a global event came.
func test_the_warning_line_runs_only_around_the_area() -> void:
	var board: HexBoard = HexBoard.new()
	var game: RefCounted = GameState.new_game(42, false)
	board.setup(game.region_map, 42, game.planet)
	var middle := RegionMap.columns * floori(RegionMap.rows / 2.0) + 2
	board.show_events([middle] as Array[int], [] as Array[int])
	assert_eq(board.warning_sides(middle).size(), 6, "one hex: all its sides")
	var next := MapPlane.neighbour_across(middle, 0)
	board.show_events([middle, next] as Array[int], [] as Array[int])
	var two := board.warning_sides(middle).size() + board.warning_sides(next).size()
	assert_eq(two, 10, "two neighbours: not the side between them")
	var ring: Array[int] = [middle]
	for side: int in MapPlane.SIDE_NEIGHBOURS.size():
		ring.append(MapPlane.neighbour_across(middle, side))
	board.show_events(ring, [] as Array[int])
	assert_eq(board.warning_sides(middle).size(), 0, "a hex inside the area: none")
	assert_eq(board.warning_sides(-1).size(), 0, "a hex not warned: none")
	board.free()


## Past a pole a hex is drawn upside down, so the side it shares with a warned neighbour
## lies elsewhere on its outline: the line must leave that drawn side out, not the map's.
func test_the_warning_line_turns_with_a_mirrored_hex() -> void:
	var board: HexBoard = HexBoard.new()
	var game: RefCounted = GameState.new_game(42, false)
	board.setup(game.region_map, 42, game.planet)
	var middle := RegionMap.columns * floori(RegionMap.rows / 2.0) + 2
	var shared := 0
	board.show_events([middle, MapPlane.neighbour_across(middle, shared)], [] as Array[int])
	for turn: Array in HexBoard.SIDE_TURNS:
		var art := HexArt.new()
		board._add_warning_lines(art, middle, Vector2.ZERO, 1.0, turn, HexBoard.WARNING_WIDTH)
		var outline := MapPlane.corners(Vector2.ZERO, 1.0)
		for side: int in MapPlane.SIDE_NEIGHBOURS.size():
			var drawn: int = turn[side]
			var middle_of_side := (outline[drawn] + outline[drawn + 1]) / 2.0
			var lined := _covers(art, middle_of_side)
			assert_eq(lined, side != shared, "turn %s, side %d" % [turn, side])
	board.free()


func _covers(art: HexArt, point: Vector2) -> bool:
	for index: int in range(0, art.points.size(), 3):
		var corners := art.points.slice(index, index + 3)
		if Geometry2D.point_is_inside_triangle(point, corners[0], corners[1], corners[2]):
			return true
	return false


func test_the_map_guide_says_the_line_goes_around_the_area() -> void:
	var rows := HexBoard.MARKS.filter(
		func(mark: Dictionary) -> bool: return mark["id"] == "Warning"
	)
	assert_eq(rows.size(), 1, "one row")
	assert_eq(rows[0]["title"], "Event coming")
	assert_eq(rows[0]["line"], "An event will strike inside this line soon.")
	assert_eq(rows[0]["swatch"], {"inset": HexBoard.WARNING_COLOR})


## The circles and rings follow the planet's palette, not the default one they are
## written in, so they match the glass around the map.
func test_the_circle_and_its_rings_take_the_planets_palette() -> void:
	var tint := PlanetPalette.DEFAULT.duplicate()
	tint["background"] = Color("2a1e18")
	tint["foam"] = Color("f0d8c8")
	PlanetPalette.apply(PlanetPalette.THEME, tint)
	var circle := HexBoard.tinted(HexBoard.POPULATION_COLOR)
	var ring := HexBoard.tinted(HexBoard.POPULATION_RING)
	var edge := HexBoard.tinted(HexBoard.RIVAL_EDGE_COLOR)
	PlanetPalette.apply(PlanetPalette.THEME, PlanetPalette.DEFAULT)
	assert_eq(circle, Color(tint["background"] as Color, 0.88), "background at 88 %")
	assert_eq(ring, tint["foam"], "a foam ring")
	assert_eq(edge, tint["background"], "rivals ringed in background")


## Predators show only in the info of a tapped hex, so the Map guide explains no mark
## for them.
func test_the_map_guide_has_no_row_about_predators() -> void:
	for mark: Dictionary in HexBoard.MARKS:
		var row := "%s %s %s" % [mark["id"], mark["title"], mark["line"]]
		assert_true(not row.to_lower().contains("predator"), row)


## A small circle is narrower than its number, so the number lies on the bare ground: on
## ice, white alone was unreadable. On every ground and every circle, the number or its
## outline must stand out.
func test_the_numbers_read_on_every_ground_and_every_circle() -> void:
	var grounds: Array[Color] = [HexBoard.KIN_COLOR]
	grounds.append_array(HexBoard.RIVAL_COLORS)
	for biome: String in BiomePalettes.PALETTES:
		for tone: Color in BiomePalettes.PALETTES[biome]:
			grounds.append(tone)
	for ground: Color in grounds:
		var contrast := maxf(
			PlanetPalette.contrast(HexBoard.NUMBER_COLOR, ground),
			PlanetPalette.contrast(HexBoard.NUMBER_OUTLINE_COLOR, ground)
		)
		assert_true(contrast >= 3.0, "%.1f on %s" % [contrast, ground.to_html(false)])
	var own := PlanetPalette.contrast(HexBoard.NUMBER_COLOR, HexBoard.NUMBER_OUTLINE_COLOR)
	assert_true(own >= 4.5, "the number on its outline: %.1f" % own)


## Many regions of the same population draw the same circle, so one draw builds it once and
## copies it, and does not work out a ring point by point for each region.
func test_regions_of_the_same_population_share_one_built_circle() -> void:
	var board: Control = HexBoard.new()
	var populations := {}
	var hexes: Array[Dictionary] = []
	for id: int in 55:
		populations[id] = int(GameState.MAX_POPULATION * 0.25)
		hexes.append({"id": id, "center": Vector2(id * 50.0, 0.0)})
	board.show_populations(populations, false)
	var built := {}
	board.circles_of(hexes, built)
	assert_eq(built.size(), 1, "one circle built for 55 regions")
	board.free()


## The copies land where each circle was drawn before: one for each hex at its centre, its
## size from its population, and a rival's in the rival's colour.
func test_each_hex_gets_its_own_circle_at_its_centre() -> void:
	var board: Control = HexBoard.new()
	var few := int(GameState.MAX_POPULATION * 0.04)
	var many := int(GameState.MAX_POPULATION * 0.5)
	board.show_populations({1: few, 2: many}, false)
	var rival_color := Color("c05030")
	board.rivals = {3: {"rival": 0, "size": few, "color": rival_color}}
	var centers: Array[Vector2] = [Vector2(100, 50), Vector2(200, 50), Vector2(300, 50)]
	var hexes: Array[Dictionary] = []
	for index: int in centers.size():
		hexes.append({"id": index + 1, "center": centers[index]})
	var art: HexArt = board.circles_of(hexes, {})
	var fill := HexBoard.tinted(HexBoard.POPULATION_COLOR)
	var ring := HexBoard.tinted(HexBoard.POPULATION_RING)
	var edge := HexBoard.tinted(HexBoard.RIVAL_EDGE_COLOR)
	var expected := HexArt.new()
	_ringed(expected, board, centers[0], few, fill, ring)
	_ringed(expected, board, centers[1], many, fill, ring)
	_ringed(expected, board, centers[2], few, rival_color, edge)
	assert_eq(art.points.size(), expected.points.size(), "one circle for each hex")
	assert_eq(art.colors, expected.colors, "the rival keeps its colour")
	var off := 0.0
	for index: int in mini(art.points.size(), expected.points.size()):
		off = maxf(off, art.points[index].distance_to(expected.points[index]))
	assert_true(off < 0.001, "each circle at its hex's centre and size, off by %f" % off)
	var third := int(art.points.size() / 3.0)
	var small := _width(art, 0, third)
	var big := _width(art, third, third)
	assert_true(big > small, "a bigger population, a bigger circle: %f %f" % [small, big])
	board.free()


func _ringed(
	art: HexArt, board: Control, center: Vector2, population: int, fill: Color, ring: Color
) -> void:
	var share := sqrt(population / float(GameState.MAX_POPULATION))
	var radius: float = board.zoom_radius * HexBoard.MAX_CIRCLE * share
	var rounded := snappedf(radius, HexBoard.CIRCLE_STEP)
	art.draw_ringed(center, rounded, fill, ring, HexBoard.EDGE_WIDTH)


func _width(art: HexArt, from: int, count: int) -> float:
	var left := INF
	var right := -INF
	for index: int in range(from, from + count):
		left = minf(left, art.points[index].x)
		right = maxf(right, art.points[index].x)
	return right - left
