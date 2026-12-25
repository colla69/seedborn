## The skin tones of a creature: light, base and dark, from the shallows of its planet.
##
##   var skin: Color = CreaturePalettes.for_drop(planet)[CreaturePalettes.BASE]
extends RefCounted

const PlanetPalettes := preload("res://src/render/planet_palettes.gd")

## The keys of a palette.
const LIGHT := "light"
const BASE := "base"
const DARK := "dark"


## The palette of a creature on this planet, from its shallows, which run dark to light.
static func for_drop(planet: RefCounted) -> Dictionary:
	var shallows: Array = PlanetPalettes.for_planet(planet)["shallows"]
	return {
		LIGHT: shallows[-1],
		BASE: shallows[2],
		DARK: (shallows[0] as Color).darkened(0.35),
	}
