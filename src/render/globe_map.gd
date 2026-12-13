## The region map unrolled into the image the globe draws: one pixel per hex, the hex's
## biome color in RGB and its height in alpha. Columns are longitude and rows latitude,
## with row 0 at the north pole. Plain data, no nodes.
##
##   var colors := PlanetPalettes.base_colors(planet)
##   var image := GlobeMap.image(region_map, game.populations.keys(), colors)
##   material.set_shader_parameter("biome_map", ImageTexture.create_from_image(image))
##   material.set_shader_parameter("sea_level", GlobeMap.sea_level(region_map, planet))
extends RefCounted

const RegionMap := preload("res://src/world/region_map.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

## How much a hex where the species lives is lightened, so its range shows on the globe.
const LIVED_LIGHTEN := 0.45
## The steps of the image's 8-bit alpha, which holds the height.
const ALPHA_STEPS := 255.0


## The hexes in lived_ids are drawn lighter than their biome. biome_colors maps a biome to
## its colour, such as a planet's from PlanetPalettes.base_colors.
static func image(
	region_map: RefCounted, lived_ids: Array = [], biome_colors: Dictionary = HexBoard.BIOME_COLORS
) -> Image:
	var columns := RegionMap.columns
	var found := Image.create_empty(columns, RegionMap.rows, false, Image.FORMAT_RGBA8)
	for region: Dictionary in region_map.regions:
		var id: int = region["id"]
		var color: Color = biome_colors.get(region["biome"], HexBoard.UNKNOWN_BIOME_COLOR)
		if lived_ids.has(id):
			color = color.lightened(LIVED_LIGHTEN)
		color.a = region["height"]
		found.set_pixel(id % columns, floori(id / float(columns)), color)
	return found


## The height below which the globe lies flat as sea, since the map makes the lowest
## SEA_SHARE of hexes sea. It sits half a step of the image's 8-bit alpha below the lowest
## land hex, as the image stores it (Image cuts the decimals off), so the shader never draws
## that hex as sea. 0 on a planet without liquid.
static func sea_level(region_map: RefCounted, planet: RefCounted) -> float:
	if planet.liquid == RegionMap.NO_LIQUID:
		return 0.0
	var heights: Array[float] = []
	for region: Dictionary in region_map.regions:
		heights.append(region["height"])
	heights.sort()
	var lowest_land := heights[mini(
		ceili(heights.size() * RegionMap.SEA_SHARE), heights.size() - 1
	)]
	return (floorf(lowest_land * ALPHA_STEPS) - 0.5) / ALPHA_STEPS
