## Which border two biomes get where they meet. Each biome has a height and an edge
## material, so a new biome needs only those two, not a border for every pair.
##   BiomeBorders.kind("open_sea", "plains")  # COAST
extends RefCounted

const WATER := "water"
const LOW := "low"
const HIGH := "high"

const HEIGHT := {
	"open_sea": WATER,
	"shallows": WATER,
	"plains": LOW,
	"dust_desert": LOW,
	"ice_sheet": LOW,
	"deep_caves": LOW,
	"lava_field": LOW,
	"volcanic_vents": LOW,
	"highlands": HIGH,
	"crystal_spires": HIGH,
}
const MATERIAL := {
	"open_sea": "foam",
	"shallows": "foam",
	"plains": "grass",
	"dust_desert": "dust",
	"ice_sheet": "snow",
	"deep_caves": "dark rock",
	"lava_field": "ash",
	"volcanic_vents": "ash",
	"highlands": "gravel",
	"crystal_spires": "crystal grit",
}
const DEFAULT_HEIGHT := LOW
const DEFAULT_MATERIAL := "dust"
const MATERIAL_COLORS := {
	"foam": Color("e8f4f6"),
	"grass": Color("5f8f4c"),
	"dust": Color("c4a25a"),
	"snow": Color("f2f8fa"),
	"dark rock": Color("332c40"),
	"ash": Color("2e2a2a"),
	"gravel": Color("85745a"),
	"crystal grit": Color("d6c2f2"),
}
## Biomes that get a cooled-rock rim against anything but water.
const HOT := ["lava_field", "volcanic_vents"]
const SAND_COLOR := Color("e6d39a")

const COAST := "coast"
const WATER_FADE := "water_fade"
const HOT_RIM := "hot_rim"
const CLIFF := "cliff"
const BLEND := "blend"

const _RANK := {WATER: 0, LOW: 1, HIGH: 2}


## The first rule that fits: water meets land, water meets water, a hot biome, different
## heights, then the same height.
static func kind(a: String, b: String) -> String:
	var a_wet := height(a) == WATER
	var b_wet := height(b) == WATER
	if a_wet != b_wet:
		return COAST
	if a_wet:
		return WATER_FADE
	if is_hot(a) or is_hot(b):
		return HOT_RIM
	if height(a) != height(b):
		return CLIFF
	return BLEND


## The higher biome of the two; a on a tie.
static func high_side(a: String, b: String) -> String:
	return b if _RANK[height(b)] > _RANK[height(a)] else a


static func height(biome: String) -> String:
	return HEIGHT.get(biome, DEFAULT_HEIGHT)


static func material_color(biome: String) -> Color:
	return MATERIAL_COLORS[MATERIAL.get(biome, DEFAULT_MATERIAL)]


static func is_hot(biome: String) -> bool:
	return HOT.has(biome)


## The strip a coast gets on its land side: sand, snow beside ice, black sand beside
## a hot biome.
static func coast_color(land: String) -> Color:
	if land == "ice_sheet" or is_hot(land):
		return material_color(land)
	return SAND_COLOR
