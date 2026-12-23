## The colours of the map's badges and rings.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")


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
