extends "res://tests/test_case.gd"

const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const MIN_TONES := 3
## Each tone is at least this much lighter than the one before, so the bands read in grey.
const TONE_STEP := 0.04
## Two biomes' base tones differ by this much in lightness...
const BASE_LIGHTNESS_GAP := 0.05
## ...or by this much in sRGB distance.
const BASE_COLOR_GAP := 0.25
## The shader's palettes uniform: 11 biome indices of 5 tones.
const SHADER_TONES := 55


func test_every_biome_has_three_to_five_tones_from_dark_to_light() -> void:
	for biome: String in HexBoard.BIOME_COLORS:
		assert_true(BiomePalettes.PALETTES.has(biome), "%s has a palette" % biome)
		var tones: Array = BiomePalettes.PALETTES[biome]
		assert_true(
			tones.size() >= MIN_TONES and tones.size() <= BiomePalettes.MAX_TONES,
			"%s has %d tones" % [biome, tones.size()]
		)
		for index: int in range(1, tones.size()):
			var step := _luminance(tones[index]) - _luminance(tones[index - 1])
			assert_true(step >= TONE_STEP, "%s tone %d is %.3f lighter" % [biome, index, step])


func test_the_board_colors_are_the_base_tones() -> void:
	for biome: String in HexBoard.BIOME_COLORS:
		assert_eq(HexBoard.BIOME_COLORS[biome], BiomePalettes.base(biome), biome)
	assert_eq(HexBoard.UNKNOWN_BIOME_COLOR, BiomePalettes.base("not_a_biome"), "unknown")


func test_every_two_base_tones_tell_apart() -> void:
	var biomes: Array = HexBoard.BIOME_COLORS.keys()
	var failing: Array[String] = []
	for first: int in biomes.size():
		for second: int in range(first + 1, biomes.size()):
			var a := BiomePalettes.base(biomes[first])
			var b := BiomePalettes.base(biomes[second])
			var lightness := absf(_luminance(a) - _luminance(b))
			var distance := Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b))
			if lightness < BASE_LIGHTNESS_GAP and distance < BASE_COLOR_GAP:
				failing.append("%s and %s" % [biomes[first], biomes[second]])
	assert_eq(failing, [] as Array[String], "pairs too alike")


func test_the_board_hands_the_shader_every_palette() -> void:
	var map := RegionMap.new()
	map.regions.append({"id": 0, "biome": "plains"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	var fills: Control = board.get_child(0)
	var tones: PackedColorArray = fills.material.get_shader_parameter("palettes")
	assert_eq(tones.size(), SHADER_TONES)
	var slots := BiomePalettes.MAX_TONES
	var lava := HexBoard.BIOME_COLORS.keys().find("lava_field")
	assert_eq(tones[lava * slots], BiomePalettes.PALETTES["lava_field"][0], "lava's darkest")
	assert_eq(tones[lava * slots + 2], HexBoard.BIOME_COLORS["lava_field"], "lava's base")
	var unknown := HexBoard.UNKNOWN_BIOME_INDEX * slots + 2
	assert_eq(tones[unknown], HexBoard.UNKNOWN_BIOME_COLOR, "the unknown biome's base")
	board.free()


func _luminance(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
