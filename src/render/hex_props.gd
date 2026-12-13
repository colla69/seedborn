## The small props that stand on a hex zoomed in: trees, rocks, ice shards, crystals. The
## biome decides where props stand and what role they play; the planet decides what they
## are and their colours. Growth on plains and dust desert comes from the planet's geology,
## the sea's props from its liquid, and the other biomes keep their shapes on every planet.
## Each prop is a few flat polygons: a lit face and a shaded face split by MapLight, and a
## soft shadow toward the bottom right, which sea props do not cast.
##
##   for prop: Dictionary in HexProps.props(world_seed, id, biome, planet):
##       HexProps.draw(canvas, center, radius, prop, biome, PlanetPalettes.for_planet(planet))
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const MapLight := preload("res://src/render/map_light.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const Planet := preload("res://src/world/planet.gd")
const MapPlane := preload("res://src/game/map_plane.gd")

const MAX_PROPS := 3
## Props stand in this ring, in hex radii from the centre, so they never cover the
## population circle in the middle or the marks.
const RING_INNER := 0.55
const RING_OUTER := 0.8
## The ring's width and a prop's size are drawn in this many steps.
const STEPS := 26
## The closest two props of one hex may stand, in hex radii.
const MIN_GAP := 0.25
## A prop's size, in hex radii: the height of a tall prop.
const SIZE_MIN := 0.16
const SIZE_MAX := 0.26

## A plains hex is grown when the mean of its stand value and its neighbours' values, each
## from 0 to STAND_VALUES - 1, is at least STAND_THRESHOLD. The mean makes grown hexes
## come in stands that span several hexes.
const STAND_VALUES := 1000
const STAND_THRESHOLD := 520
## A grown hex holds this many growth props, spread over the whole hex.
const GROWN_MIN := 12
const GROWN_MAX := 18
## The closest two props of a grown hex may stand, in hex radii.
const GROWN_GAP := 0.18
## A grown prop's size, in hex radii.
const GROWN_SIZE_MIN := 0.16
const GROWN_SIZE_MAX := 0.24
## Places a grown hex tries before it settles for fewer props than it drew.
const GROWN_TRIES := 400
## A grown prop's base is drawn on a grid of this many steps across the hex.
const GROWN_GRID := 101
## Half a hex's width, from its centre to a side, in hex radii.
const HALF_WIDTH := MapPlane.SQRT3 / 2.0

const GROWTH := "growth"
## Biome → its prop role: GROWTH, "sea", or the one kind it always shows.
const ROLES := {
	"plains": GROWTH,
	"dust_desert": GROWTH,
	"open_sea": "sea",
	"shallows": "sea",
	"highlands": "rock",
	"ice_sheet": "ice_shard",
	"crystal_spires": "crystal",
	"deep_caves": "stalagmite",
	"volcanic_vents": "vent",
	"lava_field": "cooled_rock",
}
## Biomes that show fewer props than MAX_PROPS.
const MAX_BY_BIOME := {"dust_desert": 1}
## Material → its two growth kinds; the size draw picks one.
const GROWTH_KINDS := {
	"carbon": ["tree", "fern"],
	"crystal": ["shard", "shard"],
	"iron": ["spike", "spike"],
	"copper": ["branch", "branch"],
	"sulfur": ["chimney", "crust"],
	"silicon": ["bubble", "dome"],
}
## Liquid → its two sea kinds; the size draw picks one. A liquid missing here has no props.
const SEA_KINDS := {
	"water": ["kelp", "foam"],
	"ammonia": ["float_bubble", "float_bubble"],
	"methane": ["slick", "slick"],
	"molten_rock": ["crust_plate", "crust_plate"],
}
## Kind → its outline in prop sizes, the base at the origin and up as -y. Every outline is
## convex, so one straight cut splits it into two faces.
const SHAPES := {
	"tree":
	[
		Vector2(-0.08, 0),
		Vector2(0.08, 0),
		Vector2(0.36, -0.5),
		Vector2(0.4, -0.72),
		Vector2(0.28, -0.92),
		Vector2(0, -1.0),
		Vector2(-0.28, -0.92),
		Vector2(-0.4, -0.72),
		Vector2(-0.36, -0.5),
	],
	"fern":
	[Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.3, -0.5), Vector2(0, -1.0), Vector2(-0.3, -0.5)],
	"shard": [Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.02, -1.15)],
	"spike": [Vector2(-0.1, 0), Vector2(0.12, 0), Vector2(0.38, -0.95)],
	"branch":
	[
		Vector2(-0.08, 0),
		Vector2(0.08, 0),
		Vector2(0.42, -0.55),
		Vector2(0.22, -0.85),
		Vector2(-0.22, -0.85),
		Vector2(-0.42, -0.55),
	],
	"chimney": [Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0.14, -0.7), Vector2(-0.14, -0.7)],
	"crust": [Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0.32, -0.16), Vector2(-0.34, -0.14)],
	"bubble": _ARC_FULL,
	"dome": _ARC_HALF,
	"rock":
	[
		Vector2(-0.5, 0),
		Vector2(0.5, 0),
		Vector2(0.42, -0.28),
		Vector2(0.1, -0.46),
		Vector2(-0.32, -0.36),
	],
	"ice_shard": [Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.03, -1.1)],
	"crystal":
	[
		Vector2(-0.18, 0),
		Vector2(0, 0.06),
		Vector2(0.18, 0),
		Vector2(0.18, -0.85),
		Vector2(0, -1.0),
		Vector2(-0.18, -0.85),
	],
	"stalagmite": [Vector2(-0.28, 0), Vector2(0.28, 0), Vector2(0, -0.7)],
	"vent": [Vector2(-0.22, 0), Vector2(0.22, 0), Vector2(0.16, -0.55), Vector2(-0.16, -0.55)],
	"cooled_rock":
	[
		Vector2(-0.5, 0),
		Vector2(0.5, 0),
		Vector2(0.38, -0.2),
		Vector2(-0.1, -0.3),
		Vector2(-0.4, -0.2)
	],
	"kelp": [Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.04, -0.8), Vector2(-0.04, -0.8)],
	"foam": _OVAL_SMALL,
	"float_bubble": _ARC_FULL,
	"slick": _OVAL_FLAT,
	"crust_plate":
	[
		Vector2(-0.4, 0.05),
		Vector2(0.05, -0.15),
		Vector2(0.42, -0.05),
		Vector2(0.3, 0.15),
		Vector2(-0.2, 0.18)
	],
}
const _ARC_FULL: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(0.25, -0.1),
	Vector2(0.35, -0.35),
	Vector2(0.25, -0.6),
	Vector2(0, -0.7),
	Vector2(-0.25, -0.6),
	Vector2(-0.35, -0.35),
	Vector2(-0.25, -0.1),
]
const _ARC_HALF: Array[Vector2] = [
	Vector2(-0.45, 0),
	Vector2(0.45, 0),
	Vector2(0.39, -0.22),
	Vector2(0.22, -0.39),
	Vector2(0, -0.45),
	Vector2(-0.22, -0.39),
	Vector2(-0.39, -0.22),
]
const _OVAL_SMALL: Array[Vector2] = [
	Vector2(-0.25, 0),
	Vector2(-0.15, -0.09),
	Vector2(0.15, -0.09),
	Vector2(0.25, 0),
	Vector2(0.15, 0.09),
	Vector2(-0.15, 0.09),
]
const _OVAL_FLAT: Array[Vector2] = [
	Vector2(-0.5, 0),
	Vector2(-0.3, -0.14),
	Vector2(0.3, -0.14),
	Vector2(0.5, 0),
	Vector2(0.3, 0.14),
	Vector2(-0.3, 0.14),
]
## Kind → the palette tone of its colour, 0 the darkest of five. A kind missing here takes
## the darkest tone but one, so it reads against its ground.
const TONES := {
	"foam": 4, "float_bubble": 4, "slick": 0, "crust_plate": 0, "vent": 0, "cooled_rock": 0
}
const DEFAULT_TONE := 1
## How far a growth prop leans toward its material's tint.
const GROWTH_TINT := 0.5
## How much lighter the lit face is, and how much darker the shaded face.
const LIT := 0.25
const SHADED := 0.3
## The shadow: its offset and size in prop sizes, and its alpha, from the darkest tone.
const SHADOW_OFFSET := 0.12
const SHADOW_WIDTH := 0.5
const SHADOW_HEIGHT := 0.16
const SHADOW_ALPHA := 0.35


## The props of one hex, each {"kind", "at", "size"} with at and size in hex radii from the
## hex's centre, and a growth prop's "material" too.
static func props(
	world_seed: int, region_id: int, biome: String, planet: Planet
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var role: String = ROLES.get(biome, "")
	if role == "" or (role == "sea" and not SEA_KINDS.has(planet.liquid)):
		return found
	if biome == "plains" and grown(world_seed, region_id):
		return _grown_props(world_seed, region_id, planet)
	var rng := SeedRng.new(SeedRng.derive(SeedRng.derive(world_seed, "props"), str(region_id)))
	var count := mini(rng.next_int(MAX_PROPS + 1), MAX_BY_BIOME.get(biome, MAX_PROPS))
	for _index: int in count:
		var angle := TAU * rng.next_int(360) / 360.0
		var distance := lerpf(RING_INNER, RING_OUTER, rng.next_int(STEPS) / float(STEPS - 1))
		var step := rng.next_int(STEPS)
		var prop := {
			"at": Vector2.from_angle(angle) * distance,
			"size": lerpf(SIZE_MIN, SIZE_MAX, step / float(STEPS - 1)),
		}
		if role == GROWTH:
			var material: String = rng.pick(planet.geology)
			prop["material"] = material
			prop["kind"] = GROWTH_KINDS[material][step % 2]
		elif role == "sea":
			prop["kind"] = SEA_KINDS[planet.liquid][step % 2]
		else:
			prop["kind"] = role
		if _apart(prop, found, MIN_GAP):
			found.append(prop)
	return found


## Whether a plains hex stands in a stand of growth: the mean of its own stand value and
## its neighbours' is at least STAND_THRESHOLD. Only plains use it.
static func grown(world_seed: int, region_id: int) -> bool:
	var stands := SeedRng.derive(world_seed, "stands")
	var total := _stand_value(stands, region_id)
	var count := 1
	for side: int in 6:
		var across := MapPlane.neighbour_across(region_id, side)
		if across >= 0:
			total += _stand_value(stands, across)
			count += 1
	return total >= STAND_THRESHOLD * count


static func _stand_value(stands: int, region_id: int) -> int:
	return SeedRng.new(SeedRng.derive(stands, str(region_id))).next_int(STAND_VALUES)


## GROWN_MIN to GROWN_MAX growth props over the whole hex, apart and inside its edge, in
## the order to draw them: from the top of the screen down, so lower ones stand in front.
static func _grown_props(world_seed: int, region_id: int, planet: Planet) -> Array[Dictionary]:
	var label := SeedRng.derive(world_seed, "stand_props")
	var rng := SeedRng.new(SeedRng.derive(label, str(region_id)))
	var wanted := rng.next_range(GROWN_MIN, GROWN_MAX)
	var found: Array[Dictionary] = []
	for _try: int in GROWN_TRIES:
		if found.size() >= wanted:
			break
		var grid := Vector2(rng.next_int(GROWN_GRID), rng.next_int(GROWN_GRID))
		var step := rng.next_int(STEPS)
		var material: String = rng.pick(planet.geology)
		var prop := {
			"at": grid / float(GROWN_GRID - 1) * 2.0 - Vector2.ONE,
			"size": lerpf(GROWN_SIZE_MIN, GROWN_SIZE_MAX, step / float(STEPS - 1)),
			"material": material,
			"kind": GROWTH_KINDS[material][step % 2],
		}
		if _inside_hex(prop) and _apart(prop, found, GROWN_GAP):
			found.append(prop)
	found.sort_custom(_higher_first)
	return found


static func _higher_first(a: Dictionary, b: Dictionary) -> bool:
	return (a["at"] as Vector2).y < (b["at"] as Vector2).y


## Whether every point of a prop's outline lies inside a pointy-top hex of radius 1.
static func _inside_hex(prop: Dictionary) -> bool:
	for point: Vector2 in SHAPES[prop["kind"]]:
		var spot: Vector2 = prop["at"] + point * prop["size"]
		var across := absf(spot.x)
		if across > HALF_WIDTH or across / MapPlane.SQRT3 + absf(spot.y) > 1.0:
			return false
	return true


## Draws one prop of a hex at center with the given radius. palettes is
## PlanetPalettes.for_planet(planet), which gives every colour.
static func draw(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	prop: Dictionary,
	biome: String,
	palettes: Dictionary
) -> void:
	var color := color_of(prop, biome, palettes)
	var scale: float = prop["size"] * radius
	var base: Vector2 = center + prop["at"] * radius
	if ROLES.get(biome, "") != "sea":
		var shadow_tone: Color = palettes[biome][0]
		canvas.draw_colored_polygon(
			_shadow(base + MapLight.DIRECTION * scale * SHADOW_OFFSET, scale),
			Color(shadow_tone.darkened(0.5), SHADOW_ALPHA)
		)
	var outline := PackedVector2Array()
	for point: Vector2 in SHAPES[prop["kind"]]:
		outline.append(base + point * scale)
	var middle := _centroid(outline)
	# The lit face is the half toward the light's source, behind it along its direction.
	var lit := _cut(outline, middle, MapLight.DIRECTION)
	var shaded := _cut(outline, middle, -MapLight.DIRECTION)
	if lit.size() >= 3:
		canvas.draw_colored_polygon(lit, color.lightened(LIT))
	if shaded.size() >= 3:
		canvas.draw_colored_polygon(shaded, color.darkened(SHADED))


## A prop's colour before the light: a tone of its biome's palette, and for a growth prop,
## leaned toward its material's tint.
static func color_of(prop: Dictionary, biome: String, palettes: Dictionary) -> Color:
	var tones: Array = palettes[biome]
	var tone: Color = tones[TONES.get(prop["kind"], DEFAULT_TONE)]
	if prop.has("material"):
		return tone.lerp(PlanetPalettes.GEOLOGY_TINTS[prop["material"]], GROWTH_TINT)
	return tone


static func _apart(prop: Dictionary, others: Array[Dictionary], gap: float) -> bool:
	for other: Dictionary in others:
		if (prop["at"] as Vector2).distance_to(other["at"]) < gap:
			return false
	return true


static func _shadow(middle: Vector2, scale: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner: int in 8:
		var angle := TAU * corner / 8.0
		points.append(
			middle + Vector2(cos(angle) * SHADOW_WIDTH, sin(angle) * SHADOW_HEIGHT) * scale
		)
	return points


static func _centroid(outline: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point: Vector2 in outline:
		sum += point
	return sum / outline.size()


## The part of a convex outline behind the line through middle, seen along toward.
static func _cut(
	outline: PackedVector2Array, middle: Vector2, toward: Vector2
) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for index: int in outline.size():
		var from := outline[index]
		var to := outline[(index + 1) % outline.size()]
		var from_side := (from - middle).dot(toward)
		var to_side := (to - middle).dot(toward)
		if from_side <= 0.0:
			kept.append(from)
		if from_side * to_side < 0.0:
			kept.append(from.lerp(to, from_side / (from_side - to_side)))
	return kept
