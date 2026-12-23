## The drawers of the fusions of data/trait_words.json, by fusion id. A fusion is one part
## that shows both of its parents: its drawer draws the first parent, the part whose place
## the fusion takes, and works a touch of the second parent into it, such as sparks between
## the teeth of a shockjaw. A drawer has the shape that creature_body_parts.gd describes;
## the part it gets holds "base", the part id of the first parent. Tier 5 adds more of the
## touch, never a larger one.
##
##   var drawer: Callable = CreatureFusionParts.drawers()["shockjaw"]
##   drawer.call(painter, behind, front, places, palette, part.merged({"base": "jaws"}))
extends RefCounted

const BodyParts := preload("res://src/render/creature_body_parts.gd")
const SenseParts := preload("res://src/render/creature_sense_parts.gd")
const MetabolismParts := preload("res://src/render/creature_metabolism_parts.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const Kit := preload("res://src/render/creature_part_kit.gd")

const WORDS_PATH := "res://data/trait_words.json"
const TOP_TIER := 5
## How many of a fusion's "after" are the parents it joins.
const PARENTS := 2
## The place of a first parent that is no Body part.
const OTHER_PLACES := {"gas_bladder": "back", "roots": "belly", "crest": "head", "horn": "head"}
## The size of a touch at a place, in pixels: the place's size, kept between these.
const TOUCH_MIN := 6.0
const TOUCH_MAX := 20.0
const SPARK := Color("c8f0ff")
const SUN := Color("ffd35a")
const HEAT := Color("ff7a3d")
const VENOM := Color("a6e35a")
const INK := Color("1b1530")
const ORE := Color("e2c48a")
const MOSS := Color("6f9a4a")
const WHITE := Color("fffaf0")
const PUPIL := Color("141a22")
## The angle between two marks that lie around a point without a pattern.
const GOLDEN := 2.39996

## Fusion id → its "from": the groups of parts its first and its second parent come from.
static var _from := {}


## Fusion id → its drawer.
static func drawers() -> Dictionary:
	var found := {}
	var touches := _touches()
	for id: String in touches:
		found[id] = _fused.bind(touches[id])
	return found


## The part id of the fusion's first parent when the species no longer holds it: the first
## of the parts that the fusion's "from" names first.
static func first_part(fusion_id: String) -> String:
	var from := _from_of(fusion_id)
	return "" if from.is_empty() else from[0][0]


## The parts without the fusions that have no drawer and without the parents of the
## others: each part whose trait id is in the "after" of a drawn fusion.
static func without_fused_parents(parts: Array[Dictionary]) -> Array[Dictionary]:
	var touches := _touches()
	var fused := {}
	for part: Dictionary in parts:
		if part["fusion"] and touches.has(part["part"]):
			# The first two are the parents it was fused from; the tree may add others.
			for id: String in (part.get("after", []) as Array).slice(0, PARENTS):
				fused[id] = true
	var shown: Array[Dictionary] = []
	for part: Dictionary in parts:
		if part["fusion"] and not touches.has(part["part"]):
			continue
		if not fused.has(part["id"]):
			shown.append(part)
	return shown


## Copies of the shown parts, in their order. Each fusion gets "base", the part of its first
## parent, whose place it takes. When a fusion took the last eyes, a small eye follows it,
## as in the sketch. parts are all the species' parts, hidden parents included.
static func with_bases(shown: Array, parts: Array[Dictionary]) -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var eye_taker := {}
	var has_eyes := false
	for part: Dictionary in shown:
		var copy := part.duplicate()
		if part["fusion"]:
			copy["base"] = first_parent(part, parts)
			if eye_taker.is_empty() and takes_eyes(part["part"]):
				eye_taker = copy
		has_eyes = has_eyes or SenseParts.EYE_PARTS.has(drawn_as(copy))
		drawn.append(copy)
	if not has_eyes and not eye_taker.is_empty():
		drawn.insert(drawn.find(eye_taker) + 1, small_eye(eye_taker, parts))
	return drawn


## The part whose drawing and place a part takes: the first parent's for a fusion that
## with_bases gave a "base", its own for any other.
static func drawn_as(part: Dictionary) -> String:
	return part.get("base", part["part"])


## Which of two parts drawn as one wins: a fusion over a plain part, else the higher tier.
static func rank(part: Dictionary) -> int:
	return int(part["tier"]) + (TOP_TIER if part["fusion"] else 0)


## The part of a fusion's first parent: that of the trait it was fused after, or else
## first_part when the species no longer holds that trait.
static func first_parent(fusion: Dictionary, parts: Array[Dictionary]) -> String:
	var after: Array = fusion.get("after", [])
	if not after.is_empty():
		for part: Dictionary in parts:
			if part["id"] == after[0]:
				return part["part"]
	return first_part(fusion["part"])


## The small eye left to a species whose last eyes went into the fusion, in the colour of
## the eyes it replaces.
static func small_eye(fusion: Dictionary, parts: Array[Dictionary]) -> Dictionary:
	var material: String = fusion["material"]
	var after: Array = fusion.get("after", [])
	for part: Dictionary in parts:
		if after.has(part["id"]) and SenseParts.EYE_PARTS.has(part["part"]):
			material = part["material"]
	return {
		"id": fusion["id"] + "_small_eye",
		"kind": "sense",
		"tier": 1,
		"part": "eyes",
		"material": material,
		"fusion": false,
		"after": [],
		SenseParts.SMALL_EYE: true,
	}


## Whether a parent of the fusion is an eye part, so a species that holds it may have no
## eyes left.
static func takes_eyes(fusion_id: String) -> bool:
	for group: Array in _from_of(fusion_id):
		if group.any(func(id: String) -> bool: return SenseParts.EYE_PARTS.has(id)):
			return true
	return false


static func _from_of(fusion_id: String) -> Array:
	if _from.is_empty():
		var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
		for fusion: Dictionary in words["fusions"]:
			_from[fusion["id"]] = fusion["from"]
	return _from.get(fusion_id, [])


static func _touches() -> Dictionary:
	return {
		"ambusher": _heat_pits,
		"sunshell": _stored_sun,
		"skyhunter": _wing_eyes,
		"trapweaver": _trembling_web,
		"lantern_lure": _lure,
		"skyfloat": _wind_fronds,
		"venom_spines": _venom_drops,
		"shockjaw": _sparks,
		"rootweb": _root_ripples,
		"echo_diver": _sound_rings,
		"tunnel_seer": _feelers,
		"vent_shell": _hot_veins,
		"spore_drifter": _drifting_spores,
		"ink_jet": _ink_clouds,
		"strain_comb": _caught_bloom,
		"crystal_eye": _lenses,
		"coil_strangler": _warm_pits,
		"thunder_crest": _bolts,
		"scavenger_swarm": _swarm,
		"tentacle_net": _glowing_tips,
		"ore_drill": _ore_flecks,
		"glide_sail": _rising_air,
		"sleep_root": _moss_mounds,
		"hunt_pack": _hunt_stripes,
	}


## Draws the first parent at the fusion's tier, then the touch of the second at the places
## of the first.
static func _fused(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary,
	touch: Callable
) -> void:
	var base: String = part.get("base", "")
	if base.is_empty():
		base = first_part(part["part"])
	var first := part.merged({"part": base, "fusion": false}, true)
	var drawer: Callable = _drawers_of(part["kind"]).get(base, Callable())
	if drawer.is_valid():
		drawer.call(painter, behind, front, places, palette, first)
	var tier := clampi(int(part["tier"]), 1, TOP_TIER)
	var place: String = BodyParts.PLACE_OF.get(base, OTHER_PLACES.get(base, "skin"))
	var anchors := _anchors(painter, places.get(place, []), place)
	if not anchors.is_empty():
		touch.call(behind, front, anchors, palette, tier)


static func _drawers_of(kind: String) -> Dictionary:
	match kind:
		BodyParts.BODY_KIND:
			return BodyParts.drawers()
		MetabolismParts.KIND:
			return MetabolismParts.drawers()
	return SenseParts.drawers()


## Where a part at spots ends, each {"at", "root", "size", "far"}: the foot of a limb, the
## top of the back, the tip of the head or the tail, the spot itself elsewhere. "size" is
## the size of a touch there.
static func _anchors(painter: RefCounted, spots: Array, place: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for spot: Dictionary in spots:
		var root: Vector2 = spot["at"]
		var size: float = spot["size"]
		var end := root
		match place:
			BodyParts.LIMBS:
				end = root + Vector2.from_angle(spot["dir"]) * painter.limb_reach(spot)
			"back":
				end = root + Vector2(0, -size * 0.45)
			"head", "tail":
				end = root + Vector2.from_angle(spot["dir"]) * size * 0.6
		(
			found
			. append(
				{
					"at": end,
					"root": root,
					"size": clampf(size, TOUCH_MIN, TOUCH_MAX),
					"far": spot["far"],
				}
			)
		)
	return found


## More of a touch at tier 5 than at tier 4.
static func _count(tier: int, at_four: int, at_five: int) -> int:
	return at_five if tier >= TOP_TIER else at_four


static func _layer(anchor: Dictionary, behind: RefCounted, front: RefCounted) -> RefCounted:
	return behind if anchor["far"] else front


## The i-th of count points spread around centre within reach, without a pattern.
static func _scattered(centre: Vector2, reach: float, i: int, count: int) -> Vector2:
	return centre + Vector2.from_angle(i * GOLDEN) * reach * sqrt((i + 0.5) / count)


static func _zigzag(from: Vector2, to: Vector2, steps: int, swing: float) -> PackedVector2Array:
	var across := (to - from).normalized().orthogonal() * swing
	var line := PackedVector2Array([from])
	for k: int in range(1, steps):
		line.append(from.lerp(to, float(k) / steps) + across * (1.0 if k % 2 else -1.0))
	line.append(to)
	return line


static func _arc(centre: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k: int in 9:
		points.append(centre + Vector2.from_angle(lerpf(from, to, k / 8.0)) * radius)
	return points


static func _glow(shapes: RefCounted, centre: Vector2, radius: float, color: Color) -> void:
	shapes.add_disc(centre, radius, Color(color, 0.55), Color(color, 0.0))
	shapes.add_disc(centre, radius * 0.35, Color(color.lightened(0.5), 0.9), Color(color, 0.5))


static func _eye_mark(
	shapes: RefCounted, centre: Vector2, size: float, palette: Dictionary
) -> void:
	shapes.add_disc(
		centre, size * 1.2, palette[CreaturePalettes.DARK], palette[CreaturePalettes.DARK]
	)
	shapes.add_disc(centre, size, WHITE, WHITE)
	var iris := centre + Vector2(size * 0.2, 0)
	shapes.add_disc(
		iris, size * 0.62, palette[CreaturePalettes.IRIS], palette[CreaturePalettes.IRIS]
	)
	shapes.add_disc(iris, size * 0.34, PUPIL, PUPIL)
	shapes.add_disc(iris + Vector2(-0.25, -0.25) * size, size * 0.16, WHITE, WHITE)


# --- Touches -------------------------------------------------------------------------
# Each touch is (behind, front, anchors, palette, tier).


## ambusher: hooks with warm pits along them that feel a body pass.
static func _heat_pits(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var pits := _count(tier, 2, 3)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for k: int in pits:
			var pit: Vector2 = (anchor["root"] as Vector2).lerp(anchor["at"], 0.3 + 0.2 * k)
			shapes.add_disc(pit, size * 0.4, Color(HEAT, 0.45), Color(HEAT, 0.0))
			shapes.add_disc(pit, size * 0.14, palette[CreaturePalettes.DARK], Color(HEAT, 0.6))


## sunshell: a shell that holds a glow of stored sunlight, with motes of it inside.
static func _stored_sun(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var motes := _count(tier, 3, 6)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var centre: Vector2 = anchor["at"]
		shapes.add_disc(centre, size * 1.3, Color(SUN, 0.4), Color(SUN, 0.0))
		for i: int in motes:
			shapes.add_disc(_scattered(centre, size, i, motes), size * 0.1, SUN, Color(SUN, 0.5))
		if tier >= TOP_TIER:
			for i: int in 5:
				var out := Vector2.from_angle(-PI * (0.15 + 0.7 * i / 4.0))
				var ray := PackedVector2Array(
					[centre + out * size * 0.9, centre + out * size * 1.4]
				)
				shapes.add_stroke(ray, Color(SUN, 0.7), 2.0)


## skyhunter: wings marked with eyes that watch from on high.
static func _wing_eyes(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var eyes := _count(tier, 1, 2)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for k: int in eyes:
			var mark: Vector2 = anchor["at"] + Vector2.from_angle(-PI / 2 - 0.55) * size * (0.5 + k)
			_eye_mark(shapes, mark, size * 0.28, palette)


## trapweaver: a web strung from the spinneret, with dew beads that tremble on it.
static func _trembling_web(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var threads := _count(tier, 5, 7)
	var rings := _count(tier, 2, 3)
	var line := Color(palette[CreaturePalettes.LIGHT], 0.7)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var hub: Vector2 = anchor["at"] + Vector2(0, -TOUCH_MAX)
		var reach := TOUCH_MAX * 1.6
		var tips := PackedVector2Array()
		for i: int in threads:
			var tip := hub + Vector2.from_angle(PI * (0.6 + 0.8 * i / (threads - 1.0))) * reach
			tips.append(tip)
			shapes.add_stroke(PackedVector2Array([hub, tip]), line, 1.2)
		for r: int in rings:
			var share := (r + 1.0) / (rings + 1.0)
			var ring := PackedVector2Array()
			for tip: Vector2 in tips:
				ring.append(hub.lerp(tip, share))
			shapes.add_stroke(ring, line, 1.0)
			shapes.add_disc(ring[r % ring.size()], 2.2, WHITE, Color(WHITE, 0.4))


## lantern_lure: a lit bait on a stalk that dangles in front of the part.
static func _lure(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var anchor: Dictionary = anchors[0]
	var shapes := _layer(anchor, behind, front)
	var size: float = anchor["size"]
	var root: Vector2 = anchor["at"]
	var lamp := root + Vector2(size * 1.1, -size * 0.4)
	var stalk: Color = palette[CreaturePalettes.DARK]
	var path := PackedVector2Array(
		[root, root + Vector2(size * 0.4, -size * 1.4), lamp + Vector2(0, -size * 0.6), lamp]
	)
	shapes.add_stroke(path, stalk, 2.2)
	var glow: Color = palette[CreaturePalettes.GLOW]
	_glow(shapes, lamp, size * 0.7, glow)
	if tier >= TOP_TIER:
		for k: int in 2:
			shapes.add_stroke(_arc(lamp, size * (0.9 + 0.3 * k), 0.0, TAU), Color(glow, 0.35), 1.4)


## skyfloat: fronds on the bladder that stream back in the wind.
static func _wind_fronds(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var fronds := _count(tier, 3, 5)
	var tone: Color = palette[CreaturePalettes.FIN][0]
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for i: int in fronds:
			var root: Vector2 = anchor["at"] + Vector2(size * (0.8 - 1.6 * i / (fronds - 1.0)), 0)
			var tip := root + Vector2(-size * 0.9, -size * 1.1)
			var bend := root + Vector2(size * 0.2, -size * 0.8)
			shapes.add_stroke(_curve(root, bend, tip), Color(tone, 0.85), 2.0)
			shapes.add_disc(tip, size * 0.12, tone, Color(tone, 0.4))


## venom_spines: the spines' tips wet with venom, dripping at tier 5.
static func _venom_drops(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var drops := _count(tier, 5, 7)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for i: int in drops:
			var out := Vector2.from_angle(-PI * (0.1 + 0.8 * i / (drops - 1.0)))
			var tip: Vector2 = anchor["at"] + out * size * 1.2
			shapes.add_disc(tip, size * 0.13, VENOM, Color(VENOM, 0.6))
			if tier >= TOP_TIER and i % 2 == 0:
				shapes.add_disc(
					tip + Vector2(0, size * 0.35), size * 0.08, VENOM, Color(VENOM, 0.4)
				)


## shockjaw: sparks that jump between the teeth.
static func _sparks(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var sparks := _count(tier, 2, 4)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var centre: Vector2 = anchor["at"]
		shapes.add_disc(centre, size * 0.8, Color(SPARK, 0.3), Color(SPARK, 0.0))
		for i: int in sparks:
			var turn := Vector2.from_angle(i * GOLDEN)
			var bolt := _zigzag(
				centre - turn * size * 0.5, centre + turn * size * 0.5, 4, size * 0.15
			)
			shapes.add_stroke(bolt, SPARK, 1.6)


## rootweb: knots of light along the roots and ripples where they meet the ground.
static func _root_ripples(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var ripples := _count(tier, 2, 3)
	var glow: Color = palette[CreaturePalettes.GLOW]
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var ground: Vector2 = anchor["at"] + Vector2(0, size * 1.2)
		for k: int in ripples:
			var rx := size * (0.6 + 0.4 * k)
			var ring := PackedVector2Array()
			for i: int in 17:
				var angle := TAU * i / 16.0
				ring.append(ground + Vector2(cos(angle) * rx, sin(angle) * rx * 0.25))
			shapes.add_stroke(ring, Color(glow, 0.5 - 0.12 * k), 1.4)
		for i: int in ripples + 1:
			var knot: Vector2 = (anchor["at"] as Vector2).lerp(ground, (i + 0.5) / (ripples + 1.0))
			shapes.add_disc(knot, size * 0.12, glow, Color(glow, 0.3))


## echo_diver: rings of sound at the edge of each fin.
static func _sound_rings(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var rings := _count(tier, 2, 3)
	var tone := Color(palette[CreaturePalettes.LIGHT], 0.6)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var centre: Vector2 = anchor["at"]
		var away := (
			(centre - (anchor["root"] as Vector2)).angle() if centre != anchor["root"] else PI / 2
		)
		for k: int in rings:
			shapes.add_stroke(
				_arc(centre, size * (0.5 + 0.35 * k), away - 0.8, away + 0.8), tone, 1.5
			)


## tunnel_seer: feelers that spray from the digging part and read each step above.
static func _feelers(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var feelers := _count(tier, 3, 5)
	var tone := Color(palette[CreaturePalettes.LIGHT], 0.85)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var root: Vector2 = anchor["at"]
		for i: int in feelers:
			var out := Vector2.from_angle(-PI * (0.2 + 0.6 * i / (feelers - 1.0)))
			var tip := root + out * size * 1.1
			shapes.add_stroke(
				_curve(root, root + out * size * 0.6 + Vector2(size * 0.2, 0), tip), tone, 1.0
			)
		if tier >= TOP_TIER:
			shapes.add_stroke(_arc(root, size * 0.6, -PI * 0.9, -PI * 0.1), Color(tone, 0.4), 1.2)


## vent_shell: veins of hot metal that glow through the armour.
static func _hot_veins(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var veins := _count(tier, 2, 4)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var centre: Vector2 = anchor["at"] + Vector2(0, size * 0.4)
		for i: int in veins:
			var y := size * (0.5 * i - 0.25 * (veins - 1))
			var vein := _zigzag(
				centre + Vector2(-size, y), centre + Vector2(size, y), 5, size * 0.15
			)
			shapes.add_stroke(vein, Color(HEAT, 0.75), 1.6)
		if tier >= TOP_TIER:
			shapes.add_disc(centre, size * 0.9, Color(HEAT, 0.3), Color(HEAT, 0.0))


## spore_drifter: spores that drift off the gliding skin.
static func _drifting_spores(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var spores := _count(tier, 2, 4)
	var tone: Color = palette[CreaturePalettes.GLOW]
	for a: int in anchors.size():
		var anchor := anchors[a]
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for i: int in spores:
			var spore: Vector2 = (
				anchor["at"] + Vector2(-size * (0.4 + 0.5 * i), size * (0.6 + 0.3 * ((a + i) % 2)))
			)
			shapes.add_disc(spore, size * 0.18, Color(tone, 0.4), Color(tone, 0.0))
			shapes.add_disc(spore, size * 0.07, tone, tone)


## ink_jet: clouds of ink that the jet leaves behind it.
static func _ink_clouds(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var puffs := _count(tier, 2, 4)
	var anchor: Dictionary = Kit.by_x(anchors)[0]
	var shapes := _layer(anchor, behind, front)
	var size: float = anchor["size"]
	for i: int in puffs:
		var puff: Vector2 = (
			anchor["at"] + Vector2(-size * (0.6 + 0.7 * i), size * 0.3 * sin(i * 2.0))
		)
		shapes.add_disc(puff, size * (0.55 - 0.06 * i), Color(INK, 0.6), Color(INK, 0.0))


## strain_comb: tiny swimmers caught in the combs.
static func _caught_bloom(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var swimmers := _count(tier, 4, 7)
	var tone: Color = palette[CreaturePalettes.GLOW]
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for i: int in swimmers:
			var swimmer := _scattered(anchor["at"], size * 0.8, i, swimmers)
			shapes.add_disc(swimmer, size * 0.09, tone, Color(tone, 0.5))
			var tail := PackedVector2Array([swimmer, swimmer + Vector2(-size * 0.18, size * 0.05)])
			shapes.add_stroke(tail, Color(tone, 0.6), 1.0)


## crystal_eye: plates grown into lenses that look around.
static func _lenses(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var lenses := _count(tier, 3, 5)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for i: int in lenses:
			var out := Vector2.from_angle(-PI * (0.15 + 0.7 * i / (lenses - 1.0)))
			var lens: Vector2 = anchor["at"] + Vector2(out.x * size, out.y * size * 0.5)
			_eye_mark(shapes, lens, size * 0.22, palette)


## coil_strangler: warm pits along the coils that find prey by its heat.
static func _warm_pits(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var pits := _count(tier, 3, 5)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var root: Vector2 = anchor["root"]
		for i: int in pits:
			var pit := root.lerp(anchor["at"], i / maxf(pits - 1.0, 1.0)) + Vector2(0, -size * 0.3)
			shapes.add_disc(pit, size * 0.3, Color(HEAT, 0.4), Color(HEAT, 0.0))
			shapes.add_disc(pit, size * 0.1, palette[CreaturePalettes.DARK], Color(HEAT, 0.5))


## thunder_crest: bolts that crackle up from the crest.
static func _bolts(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var bolts := _count(tier, 2, 4)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var base: Vector2 = anchor["at"]
		for i: int in bolts:
			var out := Vector2.from_angle(-PI * (0.25 + 0.5 * i / maxf(bolts - 1.0, 1.0)))
			var bolt := _zigzag(base + out * size * 0.4, base + out * size * 1.5, 4, size * 0.12)
			shapes.add_stroke(bolt, SPARK, 1.8)
			shapes.add_disc(bolt[-1], size * 0.2, Color(SPARK, 0.5), Color(SPARK, 0.0))


## scavenger_swarm: a swarm of small flyers around the part.
static func _swarm(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var flyers := _count(tier, 5, 9)
	var tone: Color = palette[CreaturePalettes.DARK]
	var anchor: Dictionary = Kit.largest(anchors)
	var shapes := _layer(anchor, behind, front)
	var size: float = anchor["size"]
	var centre: Vector2 = anchor["at"] + Vector2(0, -size)
	for i: int in flyers:
		var flyer := _scattered(centre, size * 1.2, i, flyers)
		shapes.add_disc(flyer, 1.8, tone, tone)
		var wings := PackedVector2Array(
			[flyer + Vector2(-2.5, -2), flyer, flyer + Vector2(2.5, -2)]
		)
		shapes.add_stroke(wings, Color(tone, 0.5), 1.0)


## tentacle_net: tentacle tips that glow to draw prey in, joined by a faint net at tier 5.
static func _glowing_tips(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var glow: Color = palette[CreaturePalettes.GLOW]
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		_glow(shapes, anchor["at"], anchor["size"] * 0.6, glow)
	if tier >= TOP_TIER:
		var sorted := Kit.by_x(anchors)
		for i: int in sorted.size() - 1:
			var strand := _curve(
				sorted[i]["at"],
				(sorted[i]["at"] as Vector2).lerp(sorted[i + 1]["at"], 0.5) + Vector2(0, 6),
				sorted[i + 1]["at"]
			)
			behind.add_stroke(strand, Color(glow, 0.4), 1.0)
	var lights := _count(tier, 1, 2)
	for anchor: Dictionary in anchors:
		for k: int in lights:
			var light: Vector2 = (anchor["root"] as Vector2).lerp(anchor["at"], 0.4 + 0.25 * k)
			_layer(anchor, behind, front).add_disc(light, 1.8, glow, Color(glow, 0.4))


## ore_drill: flecks of ore that shine on the drill.
static func _ore_flecks(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	_palette: Dictionary,
	tier: int
) -> void:
	var flecks := _count(tier, 3, 5)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		for i: int in flecks:
			var fleck := _scattered(anchor["at"], size * 0.7, i, flecks)
			var r := size * 0.12
			var diamond := PackedVector2Array(
				[
					fleck + Vector2(0, -r),
					fleck + Vector2(r, 0),
					fleck + Vector2(0, r),
					fleck + Vector2(-r, 0)
				]
			)
			shapes.add_polygon(diamond, PackedColorArray([WHITE, ORE, ORE.darkened(0.3), ORE]))


## glide_sail: a compass star on the sail and warm air rising above it.
static func _rising_air(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var waves := _count(tier, 2, 3)
	var anchor: Dictionary = Kit.largest(anchors)
	var shapes := _layer(anchor, behind, front)
	var size: float = anchor["size"]
	var centre: Vector2 = anchor["at"]
	var tone: Color = palette[CreaturePalettes.LIGHT]
	for i: int in 4:
		var out := Vector2.from_angle(i * PI / 2)
		var point := PackedVector2Array(
			[
				centre + out.orthogonal() * size * 0.1,
				centre + out * size * 0.4,
				centre - out.orthogonal() * size * 0.1
			]
		)
		shapes.add_polygon(point, PackedColorArray([tone, WHITE, tone]))
	for k: int in waves:
		var y := centre.y - size * (0.8 + 0.4 * k)
		var wave := _zigzag(
			Vector2(centre.x - size, y), Vector2(centre.x + size, y), 6, size * 0.08
		)
		shapes.add_stroke(wave, Color(HEAT, 0.4), 1.2)


## sleep_root: mounds of moss that grow over the sleeping feet.
static func _moss_mounds(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var tufts := _count(tier, 1, 3)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var foot: Vector2 = anchor["at"]
		var mound := Kit.oval(foot, size * 0.9, size * 0.4)
		shapes.add_fan(foot, MOSS.lightened(0.2), mound, Color(MOSS, 0.6))
		for k: int in tufts:
			var tuft := foot + Vector2(size * 0.5 * (k - (tufts - 1) / 2.0), -size * 0.3)
			shapes.add_disc(tuft, size * 0.15, palette[CreaturePalettes.LIGHT], MOSS)


## hunt_pack: hunter's stripes across the legs, and claw marks at tier 5.
static func _hunt_stripes(
	behind: RefCounted,
	front: RefCounted,
	anchors: Array[Dictionary],
	palette: Dictionary,
	tier: int
) -> void:
	var stripes := _count(tier, 2, 3)
	var tone := Color(palette[CreaturePalettes.DARK].darkened(0.3), 0.8)
	for anchor: Dictionary in anchors:
		var shapes := _layer(anchor, behind, front)
		var size: float = anchor["size"]
		var root: Vector2 = anchor["root"]
		var foot: Vector2 = anchor["at"]
		var across := (foot - root).normalized().orthogonal() * size * 0.5
		for k: int in stripes:
			var middle := root.lerp(foot, 0.25 + 0.2 * k)
			shapes.add_stroke(PackedVector2Array([middle - across, middle + across]), tone, 2.0)
		if tier >= TOP_TIER:
			for k: int in 3:
				var mark := foot + Vector2(size * (0.4 + 0.3 * k), -size * 0.2)
				shapes.add_stroke(
					PackedVector2Array([mark, mark + Vector2(size * 0.3, size * 0.25)]), tone, 1.2
				)


static func _curve(from: Vector2, bend: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in 7:
		var t := step / 6.0
		points.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))
	return points
