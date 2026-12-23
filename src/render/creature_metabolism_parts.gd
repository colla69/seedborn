## The drawers of the Metabolism parts, such as a belly, veins or gills, by part id. A
## drawer has the shape that creature_body_parts.gd describes. One Metabolism part leads:
## it draws in full and sets the build; each other one is a small hint. A higher tier makes
## a part more elaborate, not bigger: more loops, veins, cells or tips.
##
##   var lead := CreatureMetabolismParts.leading(form.parts)
##   var build := CreatureMetabolismParts.build_of(lead)
extends RefCounted

const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

const KIND := "metabolism"
const TIERS := 5
## Part id → how it thickens the trunk and the legs, at most 25 % either way: a hunter is
## lean, an ore gut hangs heavy. A part not here keeps the plain build.
const BUILDS := {
	"hunter_stomach": Vector2(0.78, 0.8),
	"ore_gut": Vector2(1.25, 1.25),
	"fat_store": Vector2(1.15, 1.1),
	"gut": Vector2(1.1, 1.0),
	"gizzard": Vector2(1.12, 1.05),
	"symbiont_gut": Vector2(1.1, 1.0),
	"scavenger_stomach": Vector2(1.05, 0.95),
	"lungs": Vector2(1.08, 1.0),
	"sleep_heart": Vector2(1.06, 0.95),
	"cells": Vector2(0.95, 0.95),
	"electric_organ": Vector2(0.95, 1.0),
	"strainer": Vector2(1.05, 0.9),
	"gas_bladder": Vector2(0.92, 0.85),
}
## Part id → how it changes the core of the drop: the size of the glow, and how many
## motes float around it. Every part also tints the core toward its own glow.
const CORES := {
	"gut": [1.25, 0],
	"lungs": [1.15, 2],
	"cells": [1.0, 6],
	"blood": [1.3, 0],
	"gills": [1.0, 3],
	"gizzard": [0.85, 4],
	"roots": [0.9, 3],
	"vent_gills": [1.1, 4],
	"sun_skin": [1.35, 0],
	"symbiont_gut": [1.0, 5],
	"spore_sacs": [0.9, 6],
	"venom_glands": [0.8, 2],
	"electric_organ": [1.2, 4],
	"gas_bladder": [1.4, 1],
	"scavenger_stomach": [0.9, 5],
	"strainer": [1.0, 4],
	"hunter_stomach": [0.75, 3],
	"ore_gut": [0.8, 6],
	"fat_store": [1.3, 2],
	"sleep_heart": [0.7, 1],
	"ink_sac": [0.85, 3],
}
## Part id → the place where its hint sits.
const HINT_PLACES := {
	"gills": "head",
	"vent_gills": "head",
	"strainer": "head",
	"venom_glands": "head",
	"roots": "belly",
	"fat_store": "back",
	"gas_bladder": "back",
	"spore_sacs": "back",
	"electric_organ": "flanks",
}
const HINT_PLACE := "skin"
## A hint is a faint glow whose width is at most this share of the body's length.
const HINT_SHARE := 0.1
const HINT_ALPHA := 0.35
## The smallest size a part on the outside is drawn at, so it shows on a small place such
## as a coil's back.
const MIN_SIZE := 30.0
## The belly of a drop: a soft disc this share of the core's radius, under the glow.
const BELLY_SHARE := 0.85
const BELLY_ALPHA := 0.6
const STEPS := 6
const SHINE := Color("fffdf0")
const PATTERN_SEED := 527


## Part id → its drawer.
static func drawers() -> Dictionary:
	return {
		"gut": _gut,
		"lungs": _lungs,
		"cells": _cells,
		"blood": _blood,
		"gills": _gills,
		"gizzard": _gizzard,
		"roots": _roots,
		"vent_gills": _vent_gills,
		"sun_skin": _sun_skin,
		"symbiont_gut": _symbiont_gut,
		"spore_sacs": _spore_sacs,
		"venom_glands": _venom_glands,
		"electric_organ": _electric_organ,
		"gas_bladder": _gas_bladder,
		"scavenger_stomach": _scavenger_stomach,
		"strainer": _strainer,
		"hunter_stomach": _hunter_stomach,
		"ore_gut": _ore_gut,
		"fat_store": _fat_store,
		"sleep_heart": _sleep_heart,
		"ink_sac": _ink_sac,
	}


## The Metabolism part that leads: the highest tier, the one unlocked last at a tie; {}
## with none. parts are in unlock order. A fusion is left out, its own drawer draws it.
static func leading(parts: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	for part: Dictionary in _drawable(parts):
		if best.is_empty() or part["tier"] >= best["tier"]:
			best = part
	return best


## The other Metabolism parts, one for each part id: the one of the highest tier, or at a
## tie the one unlocked last, the same rule as leading().
static func hinted(parts: Array[Dictionary], lead: Dictionary) -> Array[Dictionary]:
	var by_part := {}
	for part: Dictionary in _drawable(parts):
		var held: Dictionary = by_part.get(part["part"], {})
		if held.is_empty() or part["tier"] >= held["tier"]:
			by_part[part["part"]] = part
	by_part.erase(lead.get("part", ""))
	var found: Array[Dictionary] = []
	for part: Dictionary in by_part.values():
		found.append(part)
	return found


## How the lead thickens the trunk (x) and the legs (y).
static func build_of(lead: Dictionary) -> Vector2:
	return BUILDS.get(lead.get("part", ""), Vector2.ONE)


## The name of the place where the hint of part sits.
static func hint_place(part: Dictionary) -> String:
	return HINT_PLACES.get(part["part"], HINT_PLACE)


## Draws the hint of part, the index-th hint at its place: a faint glow at most a tenth of
## the body's length wide. Hints that share a spot curl around it in a tight spiral.
static func hint(
	painter: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary,
	index: int
) -> void:
	var spots: Array = places[hint_place(part)]
	var spot: Dictionary = spots[index % spots.size()]
	var radius: float = painter.body_length * HINT_SHARE / 2.0
	var turn := floori(float(index) / spots.size())
	var shift := Vector2.from_angle(turn * 2.4) * radius * sqrt(float(turn))
	var glow: Color = palette[CreaturePalettes.GLOW]
	front.add_disc(spot["at"] + shift, radius, Color(glow, HINT_ALPHA), Color(glow, 0.0))


## Changes the drop's core of radius at centre: a belly in the lead's own colour under it,
## then its size, its colour and the motes around it.
static func change_core(
	core: RefCounted, centre: Vector2, radius: float, palette: Dictionary, lead: Dictionary
) -> void:
	var belly: Color = palette[CreaturePalettes.BASE]
	core.add_disc(centre, radius * BELLY_SHARE, Color(belly, BELLY_ALPHA), Color(belly, 0.0))
	var change: Array = CORES.get(lead["part"], [1.0, 0])
	var glow: Color = palette[CreaturePalettes.GLOW]
	var size: float = radius * 0.5 * float(change[0])
	core.add_disc(centre, size, Color(glow, 0.45), Color(glow, 0.0))
	core.add_disc(centre, size * 0.3, Color(glow, 0.8), Color(glow, 0.4))
	var motes: int = change[1]
	for i: int in motes:
		var mote := centre + Vector2.from_angle(TAU * i / motes) * radius * 0.42
		core.add_disc(mote, radius * 0.07, Color(glow, 0.9), Color(glow, 0.2))


static func _drawable(parts: Array[Dictionary]) -> Array[Dictionary]:
	var known := drawers()
	return parts.filter(
		func(part: Dictionary) -> bool:
			return part["kind"] == KIND and not part["fusion"] and known.has(part["part"])
	)


static func _tier(part: Dictionary) -> int:
	return clampi(int(part["tier"]), 1, TIERS)


## Belly: a gut that coils in more loops at each tier.
static func _gut(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size: float = belly["size"]
	var loops := _tier(part) + 1
	var path := PackedVector2Array()
	var steps := loops * 8
	for i: int in steps + 1:
		var t := float(i) / steps
		var x := (t - 0.5) * size * 1.4
		var y := sin(t * loops * TAU) * size * 0.14 - size * 0.12
		path.append(belly["at"] + Vector2(x, y))
	_glow_stroke(front, _inside(painter, path), palette[CreaturePalettes.GLOW], 3.0)
	_stroke(front, _inside(painter, path), Color(palette[CreaturePalettes.DARK], 0.7), 2.4)


## Chest: two lobes with airways that branch once more at each tier.
static func _lungs(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size: float = belly["size"]
	var light: Color = palette[CreaturePalettes.LIGHT]
	var dark: Color = palette[CreaturePalettes.DARK]
	for side: float in [-1.0, 1.0]:
		var lobe: Vector2 = belly["at"] + Vector2(side * size * 0.28, -size * 0.3)
		front.add_disc(lobe, size * 0.24, Color(light, 0.5), Color(light, 0.0))
		var root: Vector2 = belly["at"] + Vector2(0, -size * 0.55)
		_branch(painter, front, root, lobe - root, _tier(part), Color(dark, 0.55), 2.2)


## Skin: restless cells, more of them at each tier.
static func _cells(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var skin: Dictionary = places["skin"][0]
	var rng := SeedRng.new(SeedRng.derive(PATTERN_SEED, "creature_cells"))
	var light: Color = palette[CreaturePalettes.LIGHT]
	var dark: Color = palette[CreaturePalettes.DARK]
	var radius: float = maxf(skin["size"] * 0.035, 2.0)
	for at: Vector2 in _scatter(painter, rng, skin, 5 + _tier(part) * 5):
		front.add_disc(at, radius, Color(light, 0.75), Color(light, 0.3))
		front.add_disc(at, radius * 0.4, Color(dark, 0.7), Color(dark, 0.7))


## Glow: hot veins from a glowing heart in the chest to the legs and the head, branching
## more at each tier.
static func _blood(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var heart: Vector2 = places["skin"][0]["at"]
	var glow: Color = palette[CreaturePalettes.GLOW]
	var ends: Array[Vector2] = [places["head"][0]["at"], places["tail"][0]["at"]]
	for leg: Dictionary in places["legs"]:
		if not leg["far"]:
			ends.append(leg["at"])
	for end: Vector2 in ends:
		var vein := end - heart
		_branch(painter, front, heart, vein * 0.9, _tier(part), Color(glow, 0.8), 5.2)
	var size := _at_least(places["belly"][0])
	front.add_disc(heart, size * 0.4, Color(glow, 0.8), Color(glow, 0.0))
	front.add_disc(heart, size * 0.18, Color(SHINE, 0.9), Color(glow, 0.8))


## Gills: frilled slits behind the head, one more at each tier.
static func _gills(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	_slits(painter, front, places["head"][0], palette, _tier(part))


## Gills over hot cracks: slits with bubbles that rise from them, more at each tier.
static func _vent_gills(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var head: Dictionary = places["head"][0]
	var size := _at_least(head)
	_slits(painter, front, head, palette, maxi(_tier(part) - 1, 1))
	var light: Color = palette[CreaturePalettes.LIGHT]
	var start: Vector2 = head["at"] - Vector2.from_angle(head["dir"]) * size * 0.6
	for i: int in _tier(part) * 2:
		var bubble := start + Vector2(sin(i * 1.7) * size * 0.25, -size * (0.5 + 0.2 * i))
		front.add_disc(bubble, size * (0.1 + 0.02 * (i % 3)), Color(light, 0.7), Color(light, 0.2))


## Belly: a grinding gizzard with more grit stones at each tier.
static func _gizzard(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size: float = belly["size"]
	var centre: Vector2 = belly["at"] + Vector2(0, -size * 0.2)
	var dark: Color = palette[CreaturePalettes.DARK]
	var stone: Array = palette[CreaturePalettes.SHELL]
	front.add_disc(centre, size * 0.36, Color(dark, 0.55), Color(dark, 0.1))
	var stones := 2 + _tier(part) * 2
	for i: int in stones:
		var at := centre + Vector2.from_angle(i * 2.4) * size * 0.24 * sqrt(float(i + 1) / stones)
		if Geometry2D.is_point_in_polygon(at, painter.trunk):
			front.add_disc(at, size * 0.05, stone[0], stone[1])


## Roots from below the belly down to the ground, forking once more at each tier.
static func _roots(
	_painter: RefCounted,
	behind: RefCounted,
	_front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size := _at_least(belly)
	var dark: Color = palette[CreaturePalettes.DARK]
	for i: int in 5:
		var root: Vector2 = belly["at"] + Vector2((i - 2) * size * 0.3, size * 0.3)
		var reach := Vector2((i - 2) * size * 0.15, size * 1.2)
		_branch(null, behind, root, reach, _tier(part), dark, 7.0)


## Skin: leaf veins along the trunk, more side veins at each tier.
static func _sun_skin(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var skin: Dictionary = places["skin"][0]
	var size: float = skin["size"]
	var leaf: Color = palette[CreaturePalettes.FIN][0]
	var from: Vector2 = skin["at"] - Vector2(size * 0.6, 0)
	var to: Vector2 = skin["at"] + Vector2(size * 0.6, 0)
	_stroke(front, _inside(painter, PackedVector2Array([from, to])), Color(leaf, 0.7), 4.0)
	var veins := 2 + _tier(part) * 2
	for i: int in veins:
		var base := from.lerp(to, (i + 0.5) / veins)
		for side: float in [-1.0, 1.0]:
			var tip := base + Vector2(size * 0.12, side * size * 0.22)
			var vein := _inside(
				painter, _curve(base, base + Vector2(size * 0.02, side * size * 0.1), tip)
			)
			_stroke(front, vein, Color(leaf, 0.55), 3.0)


## Belly: a clear window with small helpers inside, more of them at each tier.
static func _symbiont_gut(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size: float = belly["size"]
	var centre: Vector2 = belly["at"] + Vector2(0, -size * 0.1)
	var window := _ellipse(centre, size * 0.5, size * 0.3)
	window = _inside(painter, window)
	if window.size() < 3:
		return
	front.add_polygon(window, _same(Color("123f3c", 0.85), window.size()))
	front.add_disc(centre, size * 0.35, Color("3fae7c", 0.5), Color("3fae7c", 0.0))
	var helpers: Array[Color] = [Color("f6f38a"), Color("ff9ec4"), Color("8ff4ff"), Color("b8f58a")]
	var count := 3 + _tier(part) * 3
	for i: int in count:
		var at := centre + Vector2(cos(i * 2.4) * size * 0.36, sin(i * 3.1) * size * 0.18)
		var color := helpers[i % helpers.size()]
		front.add_disc(at, size * 0.07, Color(color, 0.3), Color(color, 0.0))
		front.add_disc(at, size * 0.03, color, color)
	window.append(window[0])
	_stroke(front, window, Color(palette[CreaturePalettes.LIGHT], 0.8), 2.4)


## Back: sacs that stand up in a row, one more at each tier, puffing spores.
static func _spore_sacs(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var back: Dictionary = places["back"][0]
	var size := _at_least(back)
	var tier := _tier(part)
	var base: Color = palette[CreaturePalettes.BASE]
	var light: Color = palette[CreaturePalettes.LIGHT]
	var up := Vector2.from_angle(back["dir"])
	var along := up.orthogonal()
	var sacs := tier + 1
	for i: int in sacs:
		var foot: Vector2 = back["at"] + along * size * ((i + 0.5) / sacs - 0.5) * 1.2
		var at := foot + up * size * 0.26
		var sac := PackedVector2Array()
		for k: int in 24:
			var angle := TAU * k / 24.0
			sac.append(at + up * cos(angle) * size * 0.36 + along * sin(angle) * size * 0.22)
		front.add_fan(at, light, sac, base)
		for k: int in tier + 1:
			var spore := at + up * size * (0.5 + 0.1 * k) + along * size * 0.07 * (k % 2 * 2 - 1)
			front.add_disc(spore, size * 0.05, Color(light, 0.9), Color(light, 0.3))


## Head: dripping venom glands, two at Tier 1 and one more at each tier.
static func _venom_glands(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var head: Dictionary = places["head"][0]
	var size := _at_least(head)
	var glands := _tier(part) + 1
	var glow: Color = palette[CreaturePalettes.GLOW]
	var dark: Color = palette[CreaturePalettes.DARK]
	for i: int in glands:
		var at: Vector2 = head["at"] + Vector2((i - (glands - 1) / 2.0) * size * 0.4, size * 0.35)
		front.add_disc(at, size * 0.44, Color(dark, 0.6), Color(dark, 0.2))
		front.add_disc(at, size * 0.28, glow, Color(glow, 0.5))
		front.add_disc(at + Vector2(0, size * 0.55), size * 0.12, glow, Color(glow, 0.4))


## Glows: plump cells along the flanks, and sparks off the back, more at each tier.
static func _electric_organ(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var glow: Color = palette[CreaturePalettes.GLOW]
	var dark: Color = palette[CreaturePalettes.DARK]
	for flank: Dictionary in places["flanks"]:
		var size: float = flank["size"]
		front.add_disc(flank["at"], size * 1.3, Color(glow, 0.6), Color(glow, 0.0))
		front.add_disc(flank["at"], size, dark, dark)
		front.add_disc(flank["at"], size * 0.76, glow, glow)
		front.add_disc(flank["at"] + Vector2(-0.25, -0.28) * size, size * 0.28, SHINE, SHINE)
	var back: Dictionary = places["back"][0]
	var up := Vector2.from_angle(back["dir"])
	var along := up.orthogonal()
	var sparks := _tier(part) - 1
	for i: int in sparks:
		var root: Vector2 = back["at"] + along * back["size"] * ((i + 0.5) / sparks - 0.5)
		var step: float = back["size"] * 0.1
		var bolt := PackedVector2Array(
			[
				root,
				root + up * step + along * step * 0.5,
				root + up * step * 1.4,
				root + up * step * 2.4
			]
		)
		_glow_stroke(front, bolt, glow, 2.4)


## Back: a floating bladder, with one more rib at each tier.
static func _gas_bladder(
	_painter: RefCounted,
	behind: RefCounted,
	_front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var back: Dictionary = places["back"][0]
	var size: float = back["size"]
	var centre: Vector2 = back["at"] + Vector2.from_angle(back["dir"]) * size * 0.3
	var light: Color = palette[CreaturePalettes.LIGHT]
	var base: Color = palette[CreaturePalettes.BASE]
	var rx := size * 0.5
	var ry := size * 0.34
	behind.add_fan(centre, Color(light, 0.75), _ellipse(centre, rx, ry), Color(base, 0.55))
	var ribs := _tier(part) + 1
	for i: int in ribs:
		var x := rx * ((i + 1.0) / (ribs + 1.0) * 2.0 - 1.0)
		var top := centre + Vector2(x, -ry * sqrt(1.0 - x * x / (rx * rx)))
		var bottom := centre + Vector2(x, ry * sqrt(1.0 - x * x / (rx * rx)))
		var rib := _curve(top, centre + Vector2(x * 1.25, 0), bottom)
		_stroke(behind, rib, Color(palette[CreaturePalettes.DARK], 0.35), 1.6)


## Belly: blotches of what it ate, one more at each tier.
static func _scavenger_stomach(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size: float = belly["size"]
	var dark: Color = palette[CreaturePalettes.DARK]
	var shell: Array = palette[CreaturePalettes.SHELL]
	var blotches := _tier(part) + 2
	for i: int in blotches:
		var at: Vector2 = (
			belly["at"] + Vector2(((i + 0.5) / blotches - 0.5) * size * 1.2, -size * 0.15)
		)
		at.y += sin(i * 2.3) * size * 0.08
		if Geometry2D.is_point_in_polygon(at, painter.trunk):
			var radius := size * (0.08 + 0.03 * (i % 2))
			front.add_disc(at, radius, Color(shell[2], 0.6), Color(dark, 0.0))


## Head: a comb of fine teeth under the head, two more at each tier.
static func _strainer(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var head: Dictionary = places["head"][0]
	var size: float = head["size"]
	var light: Color = palette[CreaturePalettes.LIGHT]
	var teeth := 3 + _tier(part) * 2
	var start: Vector2 = head["at"] + Vector2(-size * 0.4, size * 0.3)
	for i: int in teeth:
		var top := start + Vector2(size * 0.8 * i / (teeth - 1), 0)
		_stroke(front, PackedVector2Array([top, top + Vector2(0, size * 0.35)]), light, 1.4)


## Pattern: dark stripes over the back and ribs on the belly, more at each tier.
static func _hunter_stomach(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var skin: Dictionary = places["skin"][0]
	var size: float = skin["size"]
	var dark: Color = palette[CreaturePalettes.DARK]
	var stripes := _tier(part) + 1
	for i: int in stripes:
		var x: float = ((i + 0.5) / stripes - 0.5) * size * 1.3
		var top: Vector2 = skin["at"] + Vector2(x, -size * 0.4)
		var stripe := _curve(
			top, top + Vector2(size * 0.08, size * 0.2), top + Vector2(0, size * 0.32)
		)
		_stroke(front, _inside(painter, stripe), Color(dark, 0.7), 5.0)
	var belly: Dictionary = places["belly"][0]
	for i: int in _tier(part):
		var rib: Vector2 = (
			belly["at"] + Vector2((i - (_tier(part) - 1) / 2.0) * belly["size"] * 0.2, 0)
		)
		var line := _curve(
			rib,
			rib + Vector2(belly["size"] * 0.1, -belly["size"] * 0.2),
			rib + Vector2(0, -belly["size"] * 0.4)
		)
		_stroke(front, _inside(painter, line), Color(dark, 0.5), 2.2)


## Belly: a heavy, hanging belly plated with flecks of metal, more at each tier.
static func _ore_gut(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size: float = belly["size"]
	front.add_disc(belly["at"], size * 0.6, Color("4b4f58", 0.45), Color("4b4f58", 0.0))
	var rng := SeedRng.new(SeedRng.derive(PATTERN_SEED, "creature_ore"))
	var metals: Array[Color] = [
		Color("f0c65a"), Color("cfd8dc"), palette[CreaturePalettes.SHELL][0]
	]
	var flecks := _scatter(
		painter, rng, {"at": belly["at"], "size": size * 1.6}, 4 + _tier(part) * 6
	)
	for i: int in flecks.size():
		var at := flecks[i]
		var width := size * 0.08
		var fleck := PackedVector2Array(
			[
				at,
				at + Vector2(width, -width * 0.6),
				at + Vector2(width * 1.8, width * 0.1),
				at + Vector2(width * 0.9, width * 0.9)
			]
		)
		front.add_polygon(fleck, _same(metals[i % metals.size()], fleck.size()))


## Back: a hump with one more fold at each tier.
static func _fat_store(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var back: Dictionary = places["back"][0]
	var size: float = back["size"]
	var at: Vector2 = back["at"] + Vector2(0, size * 0.12)
	var rx := size * 0.45
	var ry := size * 0.32
	var outline := PackedVector2Array()
	for i: int in 25:
		var angle := PI + PI * i / 24.0
		outline.append(at + Vector2(cos(angle) * rx, sin(angle) * ry))
	var tones: Array = [
		palette[CreaturePalettes.LIGHT],
		palette[CreaturePalettes.BASE],
		palette[CreaturePalettes.DARK]
	]
	var corner := at - Vector2(rx, ry)
	painter.paint_part(front, outline, tones, Rect2(corner, Vector2(rx * 2, ry)), 6)
	var folds := _tier(part) - 1
	for i: int in folds:
		var x := rx * ((i + 1.0) / (folds + 1.0) * 1.6 - 0.8)
		var fold := _curve(
			at + Vector2(x, -ry * 0.7),
			at + Vector2(x + rx * 0.1, -ry * 0.35),
			at + Vector2(x, -ry * 0.05)
		)
		_stroke(front, fold, Color(palette[CreaturePalettes.DARK], 0.45), 1.8)


## Glow: a slow heart in the chest, with one more ring at each tier.
static func _sleep_heart(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var skin: Dictionary = places["skin"][0]
	var size: float = places["belly"][0]["size"]
	var glow: Color = palette[CreaturePalettes.GLOW]
	front.add_disc(skin["at"], size * 0.25, Color(glow, 0.6), Color(glow, 0.0))
	front.add_disc(skin["at"], size * 0.08, Color(glow, 0.9), Color(glow, 0.6))
	for ring: int in _tier(part):
		var circle := _ellipse(skin["at"], size * (0.14 + 0.06 * ring), size * (0.14 + 0.06 * ring))
		circle.append(circle[0])
		_stroke(front, circle, Color(glow, 0.4 - 0.05 * ring), 1.4)


## Belly: a dark ink sac, trailing one puff at Tier 1 and one more at each tier.
static func _ink_sac(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var belly: Dictionary = places["belly"][0]
	var size := _at_least(belly)
	var dark: Color = palette[CreaturePalettes.DARK]
	var at: Vector2 = belly["at"]
	front.add_disc(at, size * 0.6, dark, Color(dark, 0.6))
	front.add_disc(
		at + Vector2(-size * 0.18, -size * 0.18), size * 0.18, Color(SHINE, 0.6), Color(SHINE, 0.0)
	)
	for i: int in _tier(part):
		var puff := at + Vector2(-size * (0.7 + 0.2 * i), size * 0.1 * (i % 2))
		front.add_disc(puff, size * (0.2 - 0.024 * i), Color(dark, 0.5), Color(dark, 0.0))


## Gill slits behind the head place, count + 1 of them, each with a filled frill behind it
## and count frilled tips.
static func _slits(
	painter: RefCounted, front: RefCounted, head: Dictionary, palette: Dictionary, count: int
) -> void:
	var size := _at_least(head)
	var along := Vector2.from_angle(head["dir"])
	var across := along.orthogonal()
	var dark: Color = palette[CreaturePalettes.DARK]
	var frill: Color = palette[CreaturePalettes.FIN][0]
	var base: Vector2 = head["at"] - along * size * 0.6
	for i: int in count + 1:
		var centre := base - along * size * 0.3 * i
		var top := centre - across * size * 0.64
		var bottom := centre + across * size * 0.64
		var slit := _inside(painter, _curve(top, centre - along * size * 0.24, bottom))
		if slit.size() < 2:
			continue
		var outline := slit.duplicate()
		for k: int in range(slit.size() - 1, -1, -1):
			var bulge := sin(PI * k / (slit.size() - 1)) * 0.2 + 0.04
			outline.append(slit[k] - along * size * bulge)
		front.add_polygon(outline, _same(Color(frill, 0.85), outline.size()))
		for k: int in count:
			var tip := slit[floori(float((k + 1) * (slit.size() - 1)) / (count + 1))]
			front.add_disc(
				tip - along * size * 0.2, size * 0.07, Color(frill, 0.9), Color(frill, 0.3)
			)
		_stroke(front, slit, Color(dark, 0.8), 4.8)


## The size of spot, but at least MIN_SIZE.
static func _at_least(spot: Dictionary) -> float:
	return maxf(spot["size"], MIN_SIZE)


## A line from root by reach, which forks in two at its end, depth - 1 times more.
static func _branch(
	painter: RefCounted,
	shapes: RefCounted,
	root: Vector2,
	reach: Vector2,
	depth: int,
	color: Color,
	width: float
) -> void:
	var end := root + reach
	var line := _curve(root, root + reach * 0.5 + reach.orthogonal() * 0.12, end)
	_stroke(shapes, line if painter == null else _inside(painter, line), color, width)
	if depth <= 1:
		return
	for turn: float in [-0.5, 0.5]:
		_branch(painter, shapes, end, reach.rotated(turn) * 0.55, depth - 1, color, width * 0.75)


## count points inside the trunk around spot, at most its size away.
static func _scatter(
	painter: RefCounted, rng: SeedRng, spot: Dictionary, count: int
) -> PackedVector2Array:
	var found := PackedVector2Array()
	var size: float = spot["size"]
	for i: int in count * 4:
		if found.size() == count:
			break
		var at: Vector2 = spot["at"] + Vector2(_fraction(rng) - 0.5, _fraction(rng) - 0.5) * size
		if Geometry2D.is_point_in_polygon(at, painter.trunk):
			found.append(at)
	return found


## The longest run of path from its start that lies inside the trunk.
static func _inside(painter: RefCounted, path: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for point: Vector2 in path:
		if Geometry2D.is_point_in_polygon(point, painter.trunk):
			kept.append(point)
		elif not kept.is_empty():
			break
	return kept


static func _stroke(
	shapes: RefCounted, path: PackedVector2Array, color: Color, width: float
) -> void:
	if path.size() >= 2:
		shapes.add_stroke(path, color, width)


static func _glow_stroke(
	shapes: RefCounted, path: PackedVector2Array, color: Color, width: float
) -> void:
	_stroke(shapes, path, Color(color, 0.3), width * 3.0)
	_stroke(shapes, path, color, width)


static func _ellipse(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in 24:
		ring.append(centre + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	return ring


static func _curve(from: Vector2, bend: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in STEPS + 1:
		var t := float(step) / STEPS
		points.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))
	return points


static func _same(color: Color, count: int) -> PackedColorArray:
	var colors := PackedColorArray()
	for i: int in count:
		colors.append(color)
	return colors


static func _fraction(rng: SeedRng) -> float:
	return rng.next_int(1000) / 1000.0
