## The map's marks: the colours of its circles and rings, and the rows of the Map guide.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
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
