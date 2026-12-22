## The tones of a creature for each material of data/trait_words.json, as the approved
## sketch research/creature-sketch.html holds them in MAT: light, base and dark for the
## skin, three for a shell, two for a fin, a glow and the iris. Frost and basalt take the
## sketch's frost and magma; the others are picked by hand from the material's touch line.
## A drop has no material yet: it takes the shallows of its planet.
##
##   var skin := CreaturePalettes.of("frost")
##   var part := CreaturePalettes.mixed(CreaturePalettes.of("rust"), skin, 0.35)
extends RefCounted

const PlanetPalettes := preload("res://src/render/planet_palettes.gd")

## The keys of a palette. "shell" holds light, base and dark; "fin" light and dark.
const LIGHT := "light"
const BASE := "base"
const DARK := "dark"
const SHELL := "shell"
const FIN := "fin"
const GLOW := "glow"
const IRIS := "iris"

## Material id → light, base, dark, shell light, shell, shell dark, fin, fin dark, glow,
## iris.
const TONES := {
	"basalt":
	[
		"c98a6c",
		"80504a",
		"3d2530",
		"6e5560",
		"43323d",
		"22181f",
		"ff9d4a",
		"cf4a26",
		"ffc545",
		"ffd84a"
	],
	"frost":
	[
		"dff3f5",
		"8fc3d8",
		"3f7396",
		"8fa6d6",
		"5870ad",
		"2f3f78",
		"c9f1f2",
		"6fb9cf",
		"8ff4ff",
		"f5b13d"
	],
	"rust":
	[
		"e0a07a",
		"b05a3a",
		"5e2a1e",
		"c4805a",
		"8a4a2e",
		"4a2418",
		"f0b070",
		"b0582e",
		"ffb060",
		"7ad0e0"
	],
	"glass":
	[
		"eef8fa",
		"b8d8e0",
		"6e9aa8",
		"d0e8f0",
		"98c0cc",
		"5a8090",
		"f4fcff",
		"a8d0dc",
		"e8ffff",
		"5ab0e8"
	],
	"brine":
	[
		"e8f0ec",
		"7fa8a8",
		"2f5a62",
		"c8d8d4",
		"8aa8a8",
		"4a6a70",
		"dcefe8",
		"80b4b0",
		"bff8ee",
		"e8c050"
	],
	"spark":
	[
		"c8dcff",
		"5a7ae0",
		"22307a",
		"8a9ae8",
		"4a58b8",
		"1e2668",
		"b0e0ff",
		"4aa0f0",
		"9ae8ff",
		"ffe45c"
	],
	"dust":
	[
		"e8d8b0",
		"b89a68",
		"6a5236",
		"d0b888",
		"a08458",
		"5e4830",
		"f0dca0",
		"b8a070",
		"fff0b8",
		"7a9a4a"
	],
	"gloom":
	[
		"8a7a9a",
		"4a3e5e",
		"1e1828",
		"5e5070",
		"3a3048",
		"1a1424",
		"9a80c0",
		"5a4880",
		"c0a0ff",
		"e0d060"
	],
	"sulfur":
	[
		"f0e690",
		"c8b040",
		"6e5a1e",
		"d8c868",
		"a8902e",
		"5e4c1a",
		"f4f0a0",
		"c0a030",
		"fff870",
		"a050e0"
	],
	"copper":
	[
		"a8e0c8",
		"4a9c88",
		"1e4e44",
		"7ac0a8",
		"3a8070",
		"1e4440",
		"c0f0d8",
		"58b098",
		"a0ffe0",
		"e07a3a"
	],
	"loam":
	[
		"b89a78",
		"76583e",
		"3a2a1e",
		"9a7a58",
		"6a4c32",
		"3a281a",
		"d0b080",
		"8a6840",
		"f0d890",
		"7ac060"
	],
	"gale":
	[
		"e4eef4",
		"a0bccc",
		"5a7488",
		"c8d6e0",
		"8aa0b4",
		"4a6074",
		"f0f6fa",
		"aac4d4",
		"e0f4ff",
		"4a90d0"
	],
	"stone":
	[
		"c8c8c0",
		"8a8a84",
		"4a4a48",
		"a8a8a0",
		"74746e",
		"40403c",
		"d8d8d0",
		"9a9a92",
		"f0f0e0",
		"6aa0c0"
	],
	"feather":
	[
		"f8f0e8",
		"d8c8b8",
		"9a8678",
		"ecdcd0",
		"c4b0a0",
		"86705e",
		"fff8f0",
		"dcc8b8",
		"fffaf0",
		"4a8ac0"
	],
	"sun":
	[
		"ffe8a0",
		"e0b040",
		"8a5a14",
		"f0c860",
		"c09028",
		"70480e",
		"fff0b0",
		"e8a830",
		"fff8a0",
		"d04a2a"
	],
	"snow":
	[
		"ffffff",
		"e0e8f0",
		"9aa8b8",
		"eef2f8",
		"c8d2de",
		"8a98a8",
		"ffffff",
		"d4dee8",
		"f0f8ff",
		"4a7ab0"
	],
	"mist":
	[
		"dce4e8",
		"a4b4bc",
		"5e7078",
		"c4ccd2",
		"909ca4",
		"56626a",
		"e8eef0",
		"b0bec4",
		"e8f4ff",
		"8ab0a0"
	],
	"slime":
	[
		"c8f0a0",
		"7ac048",
		"2e6a1e",
		"a0d870",
		"60a038",
		"2a5a18",
		"e0ff9a",
		"90d050",
		"e8ff80",
		"e04a8a"
	],
	"bone":
	[
		"f4ecd8",
		"d0c4a4",
		"8a7c60",
		"e4d8bc",
		"b8a888",
		"78684c",
		"fff8e8",
		"d8ccb0",
		"fffbe8",
		"8a4a3a"
	],
	"thorn":
	[
		"b8a070",
		"7a5e38",
		"3e2c18",
		"9a7c50",
		"664c2c",
		"34240e",
		"d0c080",
		"9a8040",
		"f0e090",
		"60a040"
	],
	"salt":
	[
		"f4f4ee",
		"d4d0c4",
		"8e8a80",
		"e8e4da",
		"c0bcb0",
		"807c72",
		"ffffff",
		"d8d4c8",
		"fffff0",
		"c06a8a"
	],
	"halo":
	[
		"f0e8ff",
		"c0b0f0",
		"6a5aa8",
		"dcd0ff",
		"a898e0",
		"5e4ea0",
		"fff0ff",
		"c8b8f8",
		"fff0c0",
		"f0b040"
	],
	"shade":
	[
		"9ab4b0",
		"587a78",
		"243c3e",
		"6e8c88",
		"466460",
		"20383a",
		"a8ccc4",
		"608e88",
		"b0f0e0",
		"e0b060"
	],
	"sap":
	[
		"c8e890",
		"80b040",
		"3a6420",
		"a0c868",
		"6a9a34",
		"345a1a",
		"e0f4a0",
		"98c450",
		"f0ff90",
		"c06030"
	],
	"silk":
	[
		"f8f4f0",
		"dcd4cc",
		"a09890",
		"ece6e0",
		"c8beb6",
		"8a807a",
		"ffffff",
		"e4dcd4",
		"fffaf4",
		"6a5a9a"
	],
	"lodestone":
	[
		"9a9aa8",
		"5a5a6a",
		"26262e",
		"74748a",
		"4a4a5a",
		"22222a",
		"b0b0c8",
		"6a6a88",
		"c0c8ff",
		"e04a4a"
	],
	"filament":
	[
		"f8e8c0",
		"c8a060",
		"6a4a26",
		"e0c088",
		"a8804a",
		"5a3e20",
		"fff0c0",
		"e0b060",
		"ffe880",
		"4ac0e0"
	],
	"quartz":
	[
		"f8f0ff",
		"d8c8f0",
		"8a78b0",
		"ece0ff",
		"c0b0e8",
		"7a68a8",
		"ffffff",
		"dcd0f8",
		"f8f0ff",
		"40a0c0"
	],
	"flint":
	[
		"b8b8c0",
		"7a7a88",
		"3a3a48",
		"9898a8",
		"64647a",
		"30303e",
		"d0d0e0",
		"8888a0",
		"e0e8ff",
		"d08a3a"
	],
	"acid":
	[
		"e8ff80",
		"a8d020",
		"4a6a0a",
		"c8e850",
		"88b018",
		"405a08",
		"f0ff90",
		"b0e030",
		"f0ff40",
		"e03a8a"
	],
}
## The iris of a drop's eye, before any material: the sketch's frost iris.
const DROP_IRIS := "f5b13d"
## How far a drop's fin and glow lean from its lightest shallows tone to white.
const DROP_FIN_LIFT := 0.4
const DROP_GLOW_LIFT := 0.6


## The palette of a material, or {} for a material with no tones.
static func of(material_id: String) -> Dictionary:
	if not TONES.has(material_id):
		return {}
	var hexes: Array = TONES[material_id]
	var tones: Array[Color] = []
	for hex: String in hexes:
		tones.append(Color(hex))
	return _palette(tones)


## The palette of a drop on this planet, from its shallows, which run dark to light.
static func for_drop(planet: RefCounted) -> Dictionary:
	var shallows: Array = PlanetPalettes.for_planet(planet)["shallows"]
	var lightest: Color = shallows[-1]
	return _palette(
		[
			lightest,
			shallows[2],
			shallows[0].darkened(0.35),
			shallows[3],
			shallows[1],
			shallows[0],
			lightest.lerp(Color.WHITE, DROP_FIN_LIFT),
			shallows[3],
			lightest.lerp(Color.WHITE, DROP_GLOW_LIFT),
			Color(DROP_IRIS),
		]
	)


## palette with every tone leaned by amount toward the same tone of toward.
static func mixed(palette: Dictionary, toward: Dictionary, amount: float) -> Dictionary:
	var result := {}
	for key: String in palette:
		var value: Variant = palette[key]
		if value is Color:
			result[key] = (value as Color).lerp(toward[key], amount)
		else:
			var tones: Array[Color] = []
			for i: int in (value as Array).size():
				tones.append((value[i] as Color).lerp(toward[key][i], amount))
			result[key] = tones
	return result


static func _palette(tones: Array[Color]) -> Dictionary:
	var shell: Array[Color] = [tones[3], tones[4], tones[5]]
	var fin: Array[Color] = [tones[6], tones[7]]
	return {
		LIGHT: tones[0],
		BASE: tones[1],
		DARK: tones[2],
		SHELL: shell,
		FIN: fin,
		GLOW: tones[8],
		IRIS: tones[9],
	}
