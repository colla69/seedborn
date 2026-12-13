extends "res://tests/test_case.gd"

const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const Planet := preload("res://src/world/planet.gd")
const BiomePalettesTest := preload("res://tests/render/test_biome_palettes.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const PlanetGlobeScene := preload("res://src/render/planet_globe.tscn")
const LegendPanel := preload("res://src/game/legend_panel.gd")

const SEAS: Array[String] = ["open_sea", "shallows"]
const SHIFTED_LIQUIDS: Array[String] = ["ammonia", "methane", "molten_rock"]


func test_a_water_planet_keeps_the_base_seas() -> void:
	var palettes := PlanetPalettes.for_planet(_planet("water", ["iron", "sulfur"]))
	for sea: String in SEAS:
		assert_eq(palettes[sea], BiomePalettes.PALETTES[sea], sea)


func test_other_liquids_paint_their_own_seas() -> void:
	var seen: Array = [BiomePalettes.PALETTES["open_sea"]]
	for liquid: String in SHIFTED_LIQUIDS:
		var palettes := PlanetPalettes.for_planet(_planet(liquid, ["iron", "sulfur"]))
		var open_sea: Array = palettes["open_sea"]
		assert_true(not seen.has(open_sea), "%s has its own open sea" % liquid)
		assert_true(palettes["shallows"] != BiomePalettes.PALETTES["shallows"], liquid)
		seen.append(open_sea)


func test_shallows_are_lighter_than_open_sea_in_every_liquid() -> void:
	for liquid: String in Planet.LIQUIDS:
		var palettes := PlanetPalettes.for_planet(_planet(liquid, ["carbon", "iron"]))
		var deep := PlanetPalettes.luminance(BiomePalettes.base("open_sea", palettes))
		var shallow := PlanetPalettes.luminance(BiomePalettes.base("shallows", palettes))
		assert_true(shallow > deep, liquid)


func test_iron_plains_are_redder_than_crystal_plains() -> void:
	var iron := BiomePalettes.base("plains", PlanetPalettes.for_planet(_planet("water", ["iron"])))
	var crystal := BiomePalettes.base(
		"plains", PlanetPalettes.for_planet(_planet("water", ["crystal"]))
	)
	assert_true(_redness(iron) > _redness(crystal), "%s against %s" % [iron, crystal])


func test_lava_and_vents_keep_their_palettes_on_any_geology() -> void:
	var palettes := PlanetPalettes.for_planet(_planet("water", ["copper", "crystal"]))
	for biome: String in ["lava_field", "volcanic_vents"]:
		assert_eq(palettes[biome], BiomePalettes.PALETTES[biome], biome)


func test_a_dim_star_darkens_every_tone() -> void:
	var dim := PlanetPalettes.for_planet(_planet("water", ["silicon", "iron"], 0))
	var bright := PlanetPalettes.for_planet(_planet("water", ["silicon", "iron"], 4))
	for biome: String in dim:
		for index: int in dim[biome].size():
			var dark := PlanetPalettes.luminance(dim[biome][index])
			var light := PlanetPalettes.luminance(bright[biome][index])
			assert_true(dark < light, "%s tone %d" % [biome, index])


func test_a_thick_atmosphere_hazes_the_land() -> void:
	var clear := PlanetPalettes.for_planet(_planet("water", ["iron", "copper"], 2, 0))
	var hazy := PlanetPalettes.for_planet(_planet("water", ["iron", "copper"], 2, 4))
	assert_true(hazy["plains"] != clear["plains"])


func test_every_planet_keeps_the_palettes_in_order_and_apart() -> void:
	var failing: Array[String] = []
	for liquid: String in Planet.LIQUIDS:
		for material: String in Planet.MATERIALS:
			for light: int in [Planet.LEVEL_MIN, Planet.LEVEL_MAX]:
				for atmosphere: int in [Planet.LEVEL_MIN, Planet.LEVEL_MAX]:
					var planet := _planet(liquid, [material], light, atmosphere)
					var name := "%s %s light %d air %d" % [liquid, material, light, atmosphere]
					for problem: String in _problems(PlanetPalettes.for_planet(planet)):
						failing.append("%s: %s" % [name, problem])
	assert_eq(failing, [] as Array[String], "palettes out of order or alike")


func test_the_same_dials_give_the_same_colours() -> void:
	var planet := _planet("methane", ["sulfur", "copper", "carbon"], 1, 3)
	assert_eq(PlanetPalettes.for_planet(planet), PlanetPalettes.for_planet(planet))


func test_a_methane_board_fills_its_sea_in_methane() -> void:
	var planet := _planet("methane", ["iron", "carbon"])
	var map := RegionMap.new()
	map.regions.append({"id": 0, "biome": "open_sea"})
	var board: Control = HexBoard.new()
	board.setup(map, 42, planet)
	var methane: Array = PlanetPalettes.for_planet(planet)["open_sea"]
	assert_eq(board.fill_color("open_sea"), methane[2], "the far zoom's fill")
	assert_true(board.fill_color("open_sea") != HexBoard.BIOME_COLORS["open_sea"], "not water")
	var fills: Control = board.get_child(0)
	var tones: PackedColorArray = fills.material.get_shader_parameter("palettes")
	var sea := HexBoard.BIOME_COLORS.keys().find("open_sea") * BiomePalettes.MAX_TONES
	assert_eq(tones[sea], methane[0], "the shader's darkest sea tone")
	board.free()


func test_the_globe_paints_the_planets_sea() -> void:
	var planet := PlanetGenerator.generate(42, false)
	planet.liquid = "methane"
	var map := RegionMap.generate(42, planet)
	var globe: Node3D = PlanetGlobeScene.instantiate()
	globe.show_planet(planet, 42, map)
	var material: ShaderMaterial = globe.get_node("Globe").material_override
	var image: Image = material.get_shader_parameter("biome_map").get_image()
	var sea: Color = PlanetPalettes.base_colors(planet)["open_sea"]
	for region: Dictionary in map.regions:
		if region["biome"] == "open_sea":
			var id: int = region["id"]
			var pixel := image.get_pixel(
				id % RegionMap.columns, floori(id / float(RegionMap.columns))
			)
			# The image keeps 8 bits a channel, cut, not rounded.
			var off := Vector3(pixel.r - sea.r, pixel.g - sea.g, pixel.b - sea.b).length()
			assert_true(off < 2.0 / 255.0, "%s against %s" % [pixel, sea])
			break
	globe.free()


func test_the_map_guide_draws_marks_on_the_planets_ground() -> void:
	var planet := _planet("water", ["iron", "sulfur"])
	var guide: Control = LegendPanel.new(planet)
	var ground: Color = PlanetPalettes.base_colors(planet)[LegendPanel.MARK_GROUND]
	var swatches := guide.find_children("*", "Control", true, false).filter(
		func(node: Node) -> bool: return node is LegendPanel.Swatch
	)
	assert_true(not swatches.is_empty(), "the guide has swatches")
	for swatch: Control in swatches:
		assert_eq(swatch.ground, ground)
	guide.free()


func _problems(palettes: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for biome: String in palettes:
		var tones: Array = palettes[biome]
		for index: int in range(1, tones.size()):
			var step := (
				PlanetPalettes.luminance(tones[index]) - PlanetPalettes.luminance(tones[index - 1])
			)
			if step < BiomePalettesTest.TONE_STEP:
				found.append("%s tone %d is %.3f lighter" % [biome, index, step])
	var biomes: Array = palettes.keys()
	for first: int in biomes.size():
		for second: int in range(first + 1, biomes.size()):
			var a := BiomePalettes.base(biomes[first], palettes)
			var b := BiomePalettes.base(biomes[second], palettes)
			var lightness := absf(PlanetPalettes.luminance(a) - PlanetPalettes.luminance(b))
			var distance := Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b))
			if (
				lightness < BiomePalettesTest.BASE_LIGHTNESS_GAP
				and distance < BiomePalettesTest.BASE_COLOR_GAP
			):
				found.append("%s and %s alike" % [biomes[first], biomes[second]])
	return found


func _planet(
	liquid: String, geology: Array[String], light: int = 2, atmosphere: int = 2
) -> RefCounted:
	var planet := Planet.new()
	planet.liquid = liquid
	planet.geology = geology
	planet.light = light
	planet.atmosphere = atmosphere
	return planet


func _redness(color: Color) -> float:
	return color.r - (color.g + color.b) / 2.0
