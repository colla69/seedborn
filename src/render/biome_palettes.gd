## A small hand-picked palette for each biome, ordered from darkest to lightest. Zoomed in,
## the biome shader paints a biome's land in patches of these tones; zoomed out, the land
## shows only the middle tone, the biome's base colour in HexBoard.BIOME_COLORS.
## The tones differ by lightness first, so the biomes tell apart even in grey; the hue
## leans cooler in the shadows and warmer in the lights.
##
##   var base := BiomePalettes.base("plains")
##   var tones: Array = BiomePalettes.PALETTES["plains"]
extends RefCounted

const PALETTES := {
	"plains": [Color("4f7a4a"), Color("648f55"), Color("7fb069"), Color("9cc77a"), Color("bbdb92")],
	"highlands":
	[Color("6e5f4c"), Color("887660"), Color("a39171"), Color("bcac8a"), Color("d4c7a8")],
	"deep_caves":
	[Color("2c2638"), Color("3a3148"), Color("4a4058"), Color("5e5270"), Color("726789")],
	"open_sea":
	[Color("1c3f66"), Color("254e79"), Color("2e5e8c"), Color("3d729f"), Color("5088b2")],
	"shallows":
	[Color("34788f"), Color("418da3"), Color("4fa3b8"), Color("6fbcca"), Color("97d4dc")],
	"ice_sheet":
	[Color("a7c3d0"), Color("bbd3de"), Color("cfe3ea"), Color("e1eff3"), Color("f4fafb")],
	"volcanic_vents":
	[Color("4f2420"), Color("6d2f27"), Color("8c3b2e"), Color("a5513a"), Color("b96b4c")],
	"lava_field":
	[Color("9e3a1e"), Color("bd4a22"), Color("d9622b"), Color("ec8a3a"), Color("f8b452")],
	"crystal_spires":
	[Color("7c5aa8"), Color("9873c6"), Color("b48ee0"), Color("caaeec"), Color("dfcdf6")],
	"dust_desert":
	[Color("a6844a"), Color("c09e5a"), Color("d8b86a"), Color("e6cd8a"), Color("f1e0ae")],
}
## For a biome with no palette: plain greys around HexBoard.UNKNOWN_BIOME_COLOR.
const UNKNOWN := [
	Color("555555"), Color("6a6a6a"), Color("808080"), Color("989898"), Color("b0b0b0")
]
## The most tones a palette has, and the shader's slots per biome.
const MAX_TONES := 5


## The biome's middle tone, the one the land shows zoomed out. palettes has the shape of
## PALETTES, such as a planet's from PlanetPalettes.
static func base(biome: String, palettes: Dictionary = PALETTES) -> Color:
	var tones: Array = tones_of(biome, palettes)
	return tones[floori(tones.size() / 2.0)]


static func tones_of(biome: String, palettes: Dictionary = PALETTES) -> Array:
	return palettes.get(biome, UNKNOWN)


## MAX_TONES tones for each biome in order, then for an unknown biome, as the shader's
## palettes uniform reads them. A palette with fewer tones repeats its last tone.
static func shader_tones(biomes: Array, palettes: Dictionary = PALETTES) -> PackedColorArray:
	var flat := PackedColorArray()
	for biome: String in biomes + [""]:
		var tones: Array = tones_of(biome, palettes)
		for slot: int in MAX_TONES:
			flat.append(tones[mini(slot, tones.size() - 1)])
	return flat
