## The map's marks: the colours of its circles and rings, and the rows of the Map guide.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")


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
