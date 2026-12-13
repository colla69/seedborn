## The biome palettes of one planet: BiomePalettes.PALETTES shifted by the planet's dials,
## so a sea still reads as a sea, but in that world's liquid. The sea takes a hand-picked
## palette for the planet's liquid, the land leans toward the colour of its geology, a dim
## star darkens and cools every tone, and a thick atmosphere adds a haze. Every shift but
## the dim star keeps each tone's lightness, so each palette keeps its order from dark to
## light and the biomes still tell apart in grey. No random draws: the colours follow only
## from the dials.
##
##   var palettes := PlanetPalettes.for_planet(game.planet)
##   var plains: Color = PlanetPalettes.base_colors(game.planet)["plains"]
extends RefCounted

const BiomePalettes := preload("res://src/render/biome_palettes.gd")

const SEA_BIOMES: Array[String] = ["open_sea", "shallows"]
## A liquid missing here, water or none, keeps the base sea palettes.
const LIQUID_PALETTES := {
	"ammonia":
	{
		"open_sea":
		[Color("3a625e"), Color("4a7672"), Color("5c8a85"), Color("709e98"), Color("88b2ac")],
		"shallows":
		[Color("8cbab2"), Color("9cc6be"), Color("a8d2c9"), Color("bcdfd8"), Color("d2ebe6")],
	},
	"methane":
	{
		"open_sea":
		[Color("2a1a0a"), Color("3b2712"), Color("4a3219"), Color("5c3f22"), Color("70502e")],
		"shallows":
		[Color("5e4420"), Color("74552a"), Color("8a6630"), Color("a07a3e"), Color("b68f50")],
	},
	"molten_rock":
	{
		"open_sea":
		[Color("24120e"), Color("3a1c12"), Color("5a2614"), Color("8a3a18"), Color("c0561e")],
		"shallows":
		[Color("7a3418"), Color("9a4418"), Color("b85a1c"), Color("d0742a"), Color("e4943c")],
	},
}
## The land's lean for each material. Only the hue counts: the tint keeps each tone's
## lightness.
const GEOLOGY_TINTS := {
	"iron": Color("a8402a"),
	"sulfur": Color("d8c030"),
	"copper": Color("3a9c94"),
	"crystal": Color("b8a0e8"),
	"carbon": Color("505054"),
	"silicon": Color("c8c0a8"),
}
## How far each land tone leans toward its geology tint.
const GEOLOGY_BLEND := 0.25
## Biomes that keep their own palettes on every geology: the seas take their liquid's, lava
## and vents glow in their own colours, and the caves keep the dark of the underground,
## which also keeps them apart from the vents on an iron planet.
const UNTINTED: Array[String] = [
	"lava_field", "volcanic_vents", "deep_caves", "open_sea", "shallows"
]
## By the light level: how much darker every tone gets, and how far it leans to DIM_COLOR.
const DIM_DARKEN := {0: 0.06, 1: 0.03}
const DIM_BLEND := {0: 0.2, 1: 0.1}
const DIM_COLOR := Color("3050b0")
## By the atmosphere level: how far every tone fades toward its grey and leans to HAZE_COLOR.
const HAZE_BLEND := {3: 0.08, 4: 0.12}
const HAZE_COLOR := Color("e0e8ee")


## Biome id → its tones from dark to light, the shape of BiomePalettes.PALETTES.
static func for_planet(planet: RefCounted) -> Dictionary:
	var sea: Dictionary = LIQUID_PALETTES.get(planet.liquid, {})
	var ground := _geology_tint(planet.geology)
	var palettes := {}
	for biome: String in BiomePalettes.PALETTES:
		var tones: Array = sea.get(biome, BiomePalettes.PALETTES[biome])
		var shifted: Array[Color] = []
		for tone: Color in tones:
			var leaned := tone if UNTINTED.has(biome) else _lean(tone, ground, GEOLOGY_BLEND)
			shifted.append(_under_sky(leaned, planet))
		palettes[biome] = shifted
	return palettes


## Biome id → its middle tone, the colour the land shows zoomed out.
static func base_colors(planet: RefCounted) -> Dictionary:
	var palettes := for_planet(planet)
	var bases := {}
	for biome: String in palettes:
		bases[biome] = BiomePalettes.base(biome, palettes)
	return bases


static func _geology_tint(geology: Array[String]) -> Color:
	var sum := Color(0, 0, 0)
	for material: String in geology:
		sum += GEOLOGY_TINTS[material]
	return sum / float(maxi(geology.size(), 1))


static func _under_sky(tone: Color, planet: RefCounted) -> Color:
	var darken: float = DIM_DARKEN.get(planet.light, 0.0)
	var dimmed := _lean(tone, DIM_COLOR, DIM_BLEND.get(planet.light, 0.0))
	dimmed = Color(dimmed.r - darken, dimmed.g - darken, dimmed.b - darken)
	var haze: float = HAZE_BLEND.get(planet.atmosphere, 0.0)
	# Clamped only here, so a channel a step pushed past white can come back.
	return _lean(dimmed.lerp(_grey(dimmed), haze), HAZE_COLOR, haze).clamp()


## Adds toward's hue to tone by amount, but not its lightness, so the tone stays as light
## as it was and two tones leaned alike stay as far apart as they were.
static func _lean(tone: Color, toward: Color, amount: float) -> Color:
	var hue := toward - _grey(toward)
	return Color(tone.r + hue.r * amount, tone.g + hue.g * amount, tone.b + hue.b * amount)


static func _grey(color: Color) -> Color:
	var lightness := luminance(color)
	return Color(lightness, lightness, lightness)


## The lightness the palettes are ordered by: Rec. 709 weights on the sRGB channels.
static func luminance(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
