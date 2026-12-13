extends "res://tests/test_case.gd"

const GlobeMap := preload("res://src/render/globe_map.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

## The globe unrolls the game's own map size, 64 × 40.
const FULL_MAP := true
## One step of an 8-bit channel, the image's precision.
const CHANNEL_STEP := 1.0 / 255.0


func test_one_pixel_per_region_in_its_biome_color_and_height() -> void:
	var map := RegionMap.generate(42, PlanetGenerator.generate(42, false))
	var image := GlobeMap.image(map)
	assert_eq(image.get_size(), Vector2i(RegionMap.COLUMNS, RegionMap.ROWS))
	for region: Dictionary in map.regions:
		var id: int = region["id"]
		var pixel := image.get_pixel(id % RegionMap.COLUMNS, floori(id / float(RegionMap.COLUMNS)))
		var biome_color: Color = HexBoard.BIOME_COLORS[region["biome"]]
		assert_true(
			Color(pixel, 1.0).is_equal_approx(biome_color), "%d: %s" % [id, region["biome"]]
		)
		assert_true(absf(pixel.a - region["height"]) <= CHANNEL_STEP, str(id))


func test_same_seed_gives_same_image() -> void:
	var planet := PlanetGenerator.generate(7, false)
	assert_eq(
		GlobeMap.image(RegionMap.generate(7, planet)).get_data(),
		GlobeMap.image(RegionMap.generate(7, planet)).get_data()
	)


func test_lived_hexes_are_lighter_than_their_biome() -> void:
	var map := RegionMap.generate(42, PlanetGenerator.generate(42, false))
	var plain := GlobeMap.image(map).get_pixel(5, 0)
	var lived := GlobeMap.image(map, [5]).get_pixel(5, 0)
	assert_true(lived.get_luminance() > plain.get_luminance())
	assert_eq(lived.a, plain.a)


## The shader compares the image's rounded alpha with the level, so this test does too.
func test_sea_level_lies_between_sea_and_land_in_the_image() -> void:
	for world_seed: int in [42, 7]:
		var planet := PlanetGenerator.generate(world_seed, false)
		planet.liquid = "water"
		var map := RegionMap.generate(world_seed, planet)
		var level := GlobeMap.sea_level(map, planet)
		var image := GlobeMap.image(map)
		var heights: Array[float] = []
		for region: Dictionary in map.regions:
			heights.append(region["height"])
		heights.sort()
		var lowest_land: float = heights[ceili(heights.size() * RegionMap.SEA_SHARE)]
		for region: Dictionary in map.regions:
			var id: int = region["id"]
			var alpha := (
				image.get_pixel(id % RegionMap.COLUMNS, floori(id / float(RegionMap.COLUMNS))).a
			)
			if region["height"] >= lowest_land:
				assert_true(alpha >= level, "land hex %d drawn as sea" % id)


func test_no_sea_level_without_liquid() -> void:
	var planet := PlanetGenerator.generate(42, false)
	planet.liquid = "none"
	assert_eq(GlobeMap.sea_level(RegionMap.generate(42, planet), planet), 0.0)
