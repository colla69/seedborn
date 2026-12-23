## The map's badges and rings: their colours, and when their numbers show.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const RegionMap := preload("res://src/world/region_map.gd")


## The badges and rings follow the planet's palette, not the default one they are
## written in, so they match the glass around the map.
func test_the_badge_and_its_rings_take_the_planets_palette() -> void:
	var tint := PlanetPalette.DEFAULT.duplicate()
	tint["background"] = Color("2a1e18")
	tint["foam"] = Color("f0d8c8")
	PlanetPalette.apply(PlanetPalette.THEME, tint)
	var badge := HexBoard.tinted(HexBoard.POPULATION_COLOR)
	var ring := HexBoard.tinted(HexBoard.POPULATION_RING)
	var edge := HexBoard.tinted(HexBoard.RIVAL_EDGE_COLOR)
	var predator := HexBoard.tinted(HexBoard.PREDATOR_COLOR)
	PlanetPalette.apply(PlanetPalette.THEME, PlanetPalette.DEFAULT)
	assert_eq(badge, Color(tint["background"] as Color, 0.88), "background at 88 %")
	assert_eq(ring, tint["foam"], "a foam ring")
	assert_eq(edge, tint["background"], "rivals and predators ringed in background")
	assert_eq(predator, Color("d8402f"), "the predator keeps its red")


## A predator badge shrinks with its hex and its number does not, so the number goes before
## it spills over the badge.
func test_the_predator_numbers_hide_before_they_outgrow_their_badge() -> void:
	# On the game's map: the small test map is too narrow to zoom out that far.
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(672, 700)
	board.zoom_to(HexBoard.ZOOM_MAX_RADIUS, board.size / 2.0)
	assert_true(board.shows_predator_numbers(), "close in the badges show their numbers")
	board.zoom_to(HexBoard.PREDATOR_NUMBER_RADIUS, board.size / 2.0)
	assert_true(board.shows_predator_numbers(), "the farthest zoom with numbers")
	var font: Font = board.get_theme_default_font()
	var number := font.get_string_size(
		"88", HORIZONTAL_ALIGNMENT_LEFT, -1, HexBoard.PREDATOR_NUMBER_SIZE
	)
	var badge: Rect2 = board.predator_rect(7)
	assert_true(number.x <= badge.size.x, "%s px in a %s px badge" % [number.x, badge.size.x])
	board.zoom_to(HexBoard.PREDATOR_NUMBER_RADIUS - 1.0, board.size / 2.0)
	assert_true(not board.shows_predator_numbers(), "farther out only the badge stays")
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	board.free()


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
