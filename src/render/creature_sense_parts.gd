## The drawers of the Senses parts, such as eyes or feelers, by part id. A drawer has the
## shape that creature_body_parts.gd describes. A higher tier makes a part more elaborate,
## not bigger: more rings, facets, joints, tips or pores, as data/trait_words.json's looks
## describe the five tiers. The eye is the sketch's eye().
##
##   var drawer: Callable = CreatureSenseParts.drawers()["eyes"]
##   drawer.call(painter, behind, front, places, palette, part)
extends RefCounted

const CreaturePainter := preload("res://src/render/creature_painter.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const CreatureShapes := preload("res://src/render/creature_shapes.gd")

## The parts that take the eyes: the one with the highest tier draws them, each other one
## adds a small pair beside them.
const EYE_PARTS: Array[String] = ["eyes", "compound_eyes", "eyestalks", "night_eyes"]
## The Body parts that give a creature feet, where the tremor pads go.
const LEG_PARTS: Array[String] = ["legs", "limb_pair", "root_feet", "stilts"]
const MAX_TIER := 5

## The sketch's eye: where the iris looks, as a share of the eye's size.
const LOOK := Vector2(0.25, 0.05)
const WHITE := Color("fffaf0")
const PUPIL := Color("141a22")
const SHINE := Color.WHITE
## Where the small pairs of the second, third and fourth eye part sit, from the main eye,
## in shares of its size, and how big they are.
const PAIR_OFFSETS: Array[Vector2] = [Vector2(-1.9, 0.9), Vector2(-1.7, -1.1), Vector2(0.1, 1.7)]
const PAIR_SIZE := 0.42
const PAIR_GAP := Vector2(-0.9, 0.25)
## An eye part with this key set is the one small eye that a species keeps when a fusion
## took its last eyes, the sketch's Tier 4, at this share of the main eye's size.
const SMALL_EYE := "small_eye"
const SMALL_EYE_SIZE := 0.5
## The longest step of a pressure line, in sizes of its flank places.
const LINE_GAP := 8.0
const CURVE_STEPS := 6


## Part id → its drawer.
static func drawers() -> Dictionary:
	return {
		"eyes": _eyes,
		"compound_eyes": _compound_eyes,
		"eyestalks": _eyestalks,
		"night_eyes": _night_eyes,
		"whiskers": _whiskers,
		"horn": _horn,
		"fronds": _fronds,
		"ears": _ears,
		"tongue": _tongue,
		"heat_pits": _heat_pits,
		"echo_clicks": _echo_clicks,
		"antennae": _antennae,
		"scent_pits": _scent_pits,
		"crest": _crest,
		"magnet_sense": _magnet_sense,
		"sky_compass": _sky_compass,
		"spark_sense": _spark_sense,
		"light_organs": _light_organs,
		"pressure_lines": _pressure_lines,
		"tremor_pads": _tremor_pads,
	}


static func _eyes(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	for spot: Dictionary in _eye_spots(places, part):
		_eye(front, spot["at"], spot["size"], palette, _tier(part))


static func _compound_eyes(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	for spot: Dictionary in _eye_spots(places, part):
		_facet_eye(front, spot["at"], spot["size"], palette, _tier(part))


## Each eye on a stalk that rises from its place, with a knob at every joint.
static func _eyestalks(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	for spot: Dictionary in _eye_spots(places, part):
		var root: Vector2 = spot["at"]
		var size: float = spot["size"]
		var tip := root + Vector2(0.45, -2.1) * size
		var bend := root + Vector2(-0.2, -1.1) * size
		var stalk: Array[Vector3] = [
			Vector3(root.x, root.y, size * 0.32),
			Vector3(bend.x, bend.y, size * 0.24),
			Vector3(tip.x, tip.y, size * 0.2),
		]
		_paint(front, CreaturePainter.tube_outline(stalk), _skin_tones(palette))
		for joint: int in range(1, tier):
			var knob := _curve(root, bend, tip)[roundi(float(joint) / tier * CURVE_STEPS)]
			front.add_disc(
				knob, size * 0.3, palette[CreaturePalettes.BASE], palette[CreaturePalettes.DARK]
			)
		_eye(front, tip, size * 0.8, palette, tier)


## Eyes with a wide pupil and a shine of light that gathers in them.
static func _night_eyes(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var glow: Color = palette[CreaturePalettes.GLOW]
	for spot: Dictionary in _eye_spots(places, part):
		var centre: Vector2 = spot["at"]
		var q: float = spot["size"]
		front.add_disc(centre, q * 1.5, Color(glow, 0.3), Color(glow, 0.0))
		front.add_disc(
			centre, q * 1.22, palette[CreaturePalettes.DARK], palette[CreaturePalettes.DARK]
		)
		front.add_disc(centre, q, WHITE, WHITE)
		var iris := centre + LOOK * q * 0.5
		front.add_disc(iris, q * 0.88, palette[CreaturePalettes.IRIS], glow)
		front.add_disc(iris, q * 0.66, PUPIL, PUPIL)
		for k: int in tier:
			var radius := q * (0.3 + 0.08 * k)
			front.add_stroke(_arc(iris, radius, -2.6, -1.2), Color(glow, 0.7), q * 0.06)
		front.add_disc(iris + Vector2(-0.3, -0.3) * q, q * 0.18, SHINE, SHINE)


## Whiskers spread from the snout and droop at their tips; more of them each tier, and
## beads at the tips from tier 4.
static func _whiskers(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var color := Color(palette[CreaturePalettes.LIGHT], 0.9)
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var root := _forward_point(spot, 0.8)
		var count := tier + 1
		for i: int in count:
			var angle: float = spot["dir"] + lerpf(-0.6, 0.6, float(i) / (count - 1))
			var bend := root + Vector2.from_angle(angle) * size * 0.7
			var tip := root + Vector2.from_angle(angle + 0.3) * size * 1.3
			front.add_stroke(_curve(root, bend, tip), color, 1.6)
			if tier >= 4:
				front.add_disc(tip, 1.8, color, color)


## A horn on the brow that curves forward, with one more ridge each tier.
static func _horn(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var shell: Array = palette[CreaturePalettes.SHELL]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var up := _brow(spot)
		var root := _brow_point(spot, 0.75)
		var bend := root + Vector2.from_angle(up) * size * 0.6
		var tip := root + Vector2.from_angle(up + 0.5) * size * 1.0
		var horn: Array[Vector3] = [
			Vector3(root.x, root.y, size * 0.24),
			Vector3(bend.x, bend.y, size * 0.13),
			Vector3(tip.x, tip.y, size * 0.02),
		]
		_paint(front, CreaturePainter.tube_outline(horn), shell)
		var line := _curve(root, bend, tip)
		for ridge: int in range(1, tier):
			var i := roundi(float(ridge) / tier * (CURVE_STEPS - 1))
			var across := (line[i + 1] - line[i]).normalized().orthogonal()
			var half := size * 0.22 * (1.0 - float(i) / CURVE_STEPS)
			front.add_stroke(
				PackedVector2Array([line[i] - across * half, line[i] + across * half]),
				Color(shell[2], 0.7),
				1.4
			)


## Three feathery fronds from the brow, with more barbs each tier.
static func _fronds(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var fin: Array = palette[CreaturePalettes.FIN]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var root := _brow_point(spot, 0.7)
		for lean: float in [-0.5, 0.0, 0.5]:
			var angle := _brow(spot) + lean
			var tip := root + Vector2.from_angle(angle) * size * 1.2
			var bend := root + Vector2.from_angle(angle - 0.25) * size * 0.7
			var stem := _curve(root, bend, tip)
			front.add_stroke(stem, Color(fin[1], 0.85), 1.8)
			for barb: int in tier + 1:
				var t := (barb + 1.0) / (tier + 2.0)
				var base := root.lerp(bend, t).lerp(bend.lerp(tip, t), t)
				var along := (bend - root).lerp(tip - bend, t).normalized()
				for side: float in [-1.0, 1.0]:
					var out := (-along + along.orthogonal() * side).normalized() * size * 0.22
					front.add_stroke(
						PackedVector2Array([base, base + out]), Color(fin[0], 0.85), 1.2
					)


## An ear behind the head, pointing back and up, with one more fold each tier.
static func _ears(
	_painter: RefCounted,
	behind: RefCounted,
	_front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var angle := _brow(spot) - 0.7
		var root: Vector2 = spot["at"] + Vector2.from_angle(_brow(spot) - 0.5) * size * 0.6
		var middle := root + Vector2.from_angle(angle) * size * 0.45
		var tip := root + Vector2.from_angle(angle) * size * 0.95
		var ear: Array[Vector3] = [
			Vector3(root.x, root.y, size * 0.28),
			Vector3(middle.x, middle.y, size * 0.3),
			Vector3(tip.x, tip.y, size * 0.04),
		]
		_paint(behind, CreaturePainter.tube_outline(ear), _skin_tones(palette))
		var across := Vector2.from_angle(angle).orthogonal()
		for fold: int in tier:
			var shift := across * size * (fold - (tier - 1) / 2.0) * 0.1
			var line := _curve(root + shift, middle + shift * 1.4, tip - shift * 0.2)
			behind.add_stroke(
				line.slice(1, CURVE_STEPS), Color(palette[CreaturePalettes.DARK], 0.45), 1.4
			)


## A forked tongue out of the front of the head; one more tip each tier.
static func _tongue(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var color: Color = palette[CreaturePalettes.FIN][1]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var angle: float = spot["dir"] + 0.45
		var root: Vector2 = spot["at"] + Vector2.from_angle(spot["dir"] + 0.55) * size * 0.8
		var bend := root + Vector2.from_angle(angle - 0.3) * size * 0.5
		var end := root + Vector2.from_angle(angle) * size * 0.9
		front.add_stroke(_curve(root, bend, end), color, 3.0)
		var tips := tier + 1
		for i: int in tips:
			var fork := angle + lerpf(-0.5, 0.5, float(i) / (tips - 1))
			var tip := end + Vector2.from_angle(fork) * size * 0.25
			front.add_stroke(PackedVector2Array([end, tip]), color, 1.6)


## Rows of warm dimples along the snout; one more pit each tier, a second row from tier 4.
static func _heat_pits(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var glow: Color = palette[CreaturePalettes.GLOW]
	var dark: Color = palette[CreaturePalettes.DARK]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var rows := 2 if tier >= 4 else 1
		for row: int in rows:
			var count := tier + 1 - row * 2
			var from := _forward_point(spot, 0.25) + Vector2(0, size * (0.15 + 0.18 * row))
			var to := _forward_point(spot, 0.8) + Vector2(0, size * (0.15 + 0.18 * row))
			for i: int in count:
				var pit := from.lerp(to, (i + 0.5) / count)
				front.add_polygon(_ellipse(pit, size * 0.07, size * 0.045), _same(dark, 12))
				front.add_disc(pit, size * 0.035, Color(glow, 0.7), Color(glow, 0.0))


## Rings of sound in front of the head; one more ring each tier.
static func _echo_clicks(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var light: Color = palette[CreaturePalettes.LIGHT]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var dir: float = spot["dir"]
		var centre := _forward_point(spot, 0.9)
		for k: int in tier:
			var radius := size * (0.22 + 0.16 * k)
			var alpha := 0.8 - 0.1 * k
			front.add_stroke(_arc(centre, radius, dir - 0.6, dir + 0.6), Color(light, alpha), 2.0)


## Two jointed feelers from the brow, a knob at each joint and at the tip; feathery from
## tier 5.
static func _antennae(
	_painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var fin: Array = palette[CreaturePalettes.FIN]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var angle := _brow(spot) + 0.35
		var across := Vector2.from_angle(angle).orthogonal() * size * 0.18
		for side: int in 2:
			var shapes: RefCounted = front if side == 0 else behind
			var tone := Color(palette[CreaturePalettes.DARK], 1.0 if side == 0 else 0.7)
			var root := _brow_point(spot, 0.7) + across * side
			var bend := root + Vector2.from_angle(angle - 0.35) * size * 0.8
			var tip := root + Vector2.from_angle(angle + 0.15) * size * 1.5
			var line := _curve(root, bend, tip)
			shapes.add_stroke(line, tone, 1.8)
			for joint: int in range(1, tier):
				var knob := line[roundi(float(joint) / tier * CURVE_STEPS)]
				shapes.add_disc(knob, 1.8, tone, tone)
			shapes.add_disc(tip, 3.0, fin[0], fin[1])
			if tier == MAX_TIER:
				for i: int in range(2, CURVE_STEPS):
					var out := (line[i] - line[i - 1]).normalized().orthogonal() * size * 0.15
					shapes.add_stroke(PackedVector2Array([line[i], line[i] + out]), tone, 1.0)


## Flared nostrils at the snout; one more slit each tier.
static func _scent_pits(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var dark: Color = palette[CreaturePalettes.DARK]
	var light: Color = palette[CreaturePalettes.LIGHT]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var forward := Vector2.from_angle(spot["dir"])
		var across := forward.orthogonal()
		var snout := _forward_point(spot, 0.85)
		for i: int in tier:
			var slit := snout + across * size * (i - (tier - 1) / 2.0) * 0.14
			var line := _curve(slit - across * size * 0.06, slit - forward * size * 0.08, slit)
			front.add_stroke(line, dark, 2.0)
			if tier >= 3:
				front.add_stroke(line, Color(light, 0.4), 0.8)


## A fan of a crest on the brow, behind the head; one more ray each tier.
static func _crest(
	_painter: RefCounted,
	behind: RefCounted,
	_front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var fin: Array = palette[CreaturePalettes.FIN]
	var tones: Array = [fin[0], (fin[0] as Color).lerp(fin[1], 0.5), fin[1]]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var crest := CreaturePainter.fan(
			_brow_point(spot, 0.6), _brow(spot), 1.1, size, tier + 2, 0.12
		)
		_paint(behind, crest["outline"], tones)
		for ray: PackedVector2Array in crest["rays"]:
			behind.add_stroke(ray, Color(fin[1], 0.5), 1.2)


## A dark speck in the brow; one more pair of field loops around it each tier.
static func _magnet_sense(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var dark: Color = palette[CreaturePalettes.DARK]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var speck := _brow_point(spot, 0.4)
		var up := Vector2.from_angle(_brow(spot))
		front.add_disc(speck, size * 0.12, dark, dark)
		for loop: int in range(1, tier):
			var reach := size * (0.12 + 0.07 * loop)
			for side: float in [-1.0, 1.0]:
				var line := _curve(
					speck + up * size * 0.1,
					speck + up.orthogonal() * side * reach * 2.0,
					speck - up * size * 0.1
				)
				front.add_stroke(line, Color(dark, 0.45), 1.0)


## A small ring of light on the brow, with one more ray each tier.
static func _sky_compass(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var glow: Color = palette[CreaturePalettes.GLOW]
	for spot: Dictionary in places["head"]:
		var size: float = spot["size"]
		var centre := _brow_point(spot, 0.5)
		front.add_disc(centre, size * 0.3, Color(glow, 0.4), Color(glow, 0.0))
		var ring := _arc(centre, size * 0.14, 0.0, TAU)
		front.add_stroke(ring, CreaturePainter.RIM_LIGHT, 1.8)
		var rays := tier + 1
		for i: int in rays:
			var out := Vector2.from_angle(_brow(spot) + TAU * i / rays)
			front.add_stroke(
				PackedVector2Array([centre + out * size * 0.19, centre + out * size * 0.28]),
				Color(glow, 0.9),
				1.4
			)


## A pore on each flank place, with one more spark around it each tier.
static func _spark_sense(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var glow: Color = palette[CreaturePalettes.GLOW]
	var dark: Color = palette[CreaturePalettes.DARK]
	for spot: Dictionary in places["flanks"]:
		var pore: Vector2 = spot["at"]
		var size: float = spot["size"]
		front.add_disc(pore, size * 0.25, dark, dark)
		for i: int in tier:
			var out := Vector2.from_angle(-PI / 2 + TAU * i / tier)
			var kink := pore + out * size * 0.4 + out.orthogonal() * size * 0.12
			front.add_stroke(
				PackedVector2Array([pore + out * size * 0.3, kink, pore + out * size * 0.65]),
				glow,
				1.3
			)


## A glowing spot on each flank place, with one more ring each tier.
static func _light_organs(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var glow: Color = palette[CreaturePalettes.GLOW]
	for spot: Dictionary in places["flanks"]:
		var centre: Vector2 = spot["at"]
		var size: float = spot["size"]
		front.add_disc(centre, size * 0.8, Color(glow, 0.5), Color(glow, 0.0))
		front.add_disc(centre, size * 0.3, glow, Color(glow, 0.8))
		for ring: int in range(1, tier):
			var radius := size * (0.3 + 0.1 * ring)
			front.add_stroke(_arc(centre, radius, 0.0, TAU), Color(glow, 0.45), 0.9)


## A line along the flank places, with more pores along it each tier.
static func _pressure_lines(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var dark: Color = palette[CreaturePalettes.DARK]
	var spots: Array = places["flanks"]
	for i: int in spots.size() - 1:
		var from: Vector2 = spots[i]["at"]
		var to: Vector2 = spots[i + 1]["at"]
		# A plan with flanks on two sides, such as the star, has a gap between them.
		if from.distance_to(to) > maxf(spots[i]["size"], spots[i + 1]["size"]) * LINE_GAP:
			continue
		front.add_stroke(PackedVector2Array([from, to]), Color(dark, 0.4), 1.4)
		for pore: int in tier:
			var pore_at := from.lerp(to, (pore + 0.5) / tier)
			front.add_disc(pore_at, 1.4, Color(dark, 0.8), Color(dark, 0.8))


## Pads under the feet, or under the belly on a creature without legs; one more ridge on
## each pad each tier.
static func _tremor_pads(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier := _tier(part)
	var pads: Array[Dictionary] = []
	if painter.holds_any(LEG_PARTS):
		for leg: Dictionary in places["legs"]:
			var foot := Vector2(
				leg["at"].x, CreaturePainter.GROUND_Y + (0.0 if leg["far"] else 4.0)
			)
			pads.append({"at": foot, "size": leg["size"] * 0.8, "far": leg["far"]})
	else:
		for belly: Dictionary in places["belly"]:
			for side: float in [-0.5, 0.0, 0.5]:
				var under: Vector2 = belly["at"] + Vector2(belly["size"] * side, 0.0)
				pads.append({"at": under, "size": 7.0, "far": false})
	var dark: Color = palette[CreaturePalettes.DARK]
	var light: Color = palette[CreaturePalettes.LIGHT]
	for pad: Dictionary in pads:
		var shapes: RefCounted = behind if pad["far"] else front
		var centre: Vector2 = pad["at"]
		var size: float = pad["size"]
		shapes.add_polygon(_ellipse(centre, size, size * 0.4), _same(dark, 12))
		for ridge: int in tier:
			var x := centre.x + size * lerpf(-0.6, 0.6, (ridge + 0.5) / tier)
			var top := Vector2(x, centre.y - size * 0.25)
			shapes.add_stroke(
				PackedVector2Array([top, top + Vector2(0, size * 0.5)]), Color(light, 0.5), 1.0
			)


## The sketch's eye, with one more ring in the iris each tier and a halo from tier 3.
static func _eye(
	shapes: RefCounted, centre: Vector2, q: float, palette: Dictionary, tier: int
) -> void:
	var iris_tone: Color = palette[CreaturePalettes.IRIS]
	if tier >= 3:
		var glow: Color = palette[CreaturePalettes.GLOW]
		shapes.add_disc(centre, q * 1.6, Color(glow, 0.3), Color(glow, 0.0))
	shapes.add_disc(
		centre, q * 1.22, palette[CreaturePalettes.DARK], palette[CreaturePalettes.DARK]
	)
	shapes.add_disc(centre, q, WHITE, WHITE)
	var iris := centre + LOOK * q
	shapes.add_disc(iris, q * 0.72, iris_tone.lightened(0.2), iris_tone)
	for ring: int in range(1, tier):
		var radius := q * lerpf(0.5, 0.68, (ring - 1) / 3.0)
		shapes.add_stroke(_arc(iris, radius, 0.0, TAU), iris_tone.darkened(0.35), q * 0.05)
	shapes.add_disc(iris + Vector2(0.06, 0) * q, q * 0.44, PUPIL, PUPIL)
	shapes.add_disc(centre + (LOOK + Vector2(-0.16, -0.28)) * q, q * 0.2, SHINE, SHINE)


## A bulging eye of many lenses: one more ring of lenses each tier, each lens smaller.
static func _facet_eye(
	shapes: RefCounted, centre: Vector2, q: float, palette: Dictionary, tier: int
) -> void:
	var iris: Color = palette[CreaturePalettes.IRIS]
	shapes.add_disc(
		centre, q * 1.22, palette[CreaturePalettes.DARK], palette[CreaturePalettes.DARK]
	)
	shapes.add_disc(centre, q, iris.darkened(0.5), iris.darkened(0.2))
	var lens := q * 0.85 / (tier + 0.5)
	var lenses: Array[Vector2] = [centre]
	for ring: int in range(1, tier + 1):
		for i: int in ring * 6:
			lenses.append(centre + Vector2.from_angle(TAU * i / (ring * 6)) * lens * ring)
	for lens_at: Vector2 in lenses:
		var hexagon := PackedVector2Array()
		for corner: int in 6:
			hexagon.append(lens_at + Vector2.from_angle(PI / 6 + TAU * corner / 6) * lens * 0.5)
		var tone := iris.lerp(WHITE, 0.35 * (1.0 - lens_at.distance_to(centre) / q))
		shapes.add_polygon(hexagon, _same(tone, 6))
	shapes.add_disc(centre + Vector2(-0.35, -0.4) * q, q * 0.18, SHINE, Color(SHINE, 0.4))


## Where an eye part draws: the eyes of the plan for the main one, a small pair beside the
## main eye for each other one.
static func _eye_spots(places: Dictionary, part: Dictionary) -> Array[Dictionary]:
	var eyes: Array[Dictionary] = []
	eyes.assign(places["eyes"])
	if part.get(SMALL_EYE, false):
		return [{"at": eyes[0]["at"], "size": float(eyes[0]["size"]) * SMALL_EYE_SIZE}]
	var rank: int = part.get("eye_rank", 0)
	if rank == 0:
		return eyes
	var main := eyes[0]
	var size: float = main["size"]
	var base: Vector2 = main["at"] + PAIR_OFFSETS[(rank - 1) % PAIR_OFFSETS.size()] * size
	var small := size * PAIR_SIZE
	return [{"at": base, "size": small}, {"at": base + PAIR_GAP * size, "size": small}]


static func _tier(part: Dictionary) -> int:
	return clampi(int(part["tier"]), 1, MAX_TIER)


## The angle of the brow: halfway between where the head faces and straight up.
static func _brow(spot: Dictionary) -> float:
	return lerp_angle(spot["dir"], -PI / 2, 0.5)


static func _brow_point(spot: Dictionary, reach: float) -> Vector2:
	return spot["at"] + Vector2.from_angle(_brow(spot)) * spot["size"] * reach


static func _forward_point(spot: Dictionary, reach: float) -> Vector2:
	return spot["at"] + Vector2.from_angle(spot["dir"]) * spot["size"] * reach


static func _skin_tones(palette: Dictionary) -> Array:
	return [
		palette[CreaturePalettes.LIGHT],
		palette[CreaturePalettes.BASE],
		palette[CreaturePalettes.DARK]
	]


## Fills outline from its first tone at the top to its last at the bottom, with a few
## brush marks.
static func _paint(shapes: RefCounted, outline: PackedVector2Array, tones: Array) -> void:
	var box := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		box = box.expand(point)
	var colors := PackedColorArray()
	for point: Vector2 in outline:
		var t := 0.0 if box.size.y <= 0.0 else (point.y - box.position.y) / box.size.y
		var tone: Color = (tones[0] as Color).lerp(tones[1], t * 2.0)
		if t > 0.5:
			tone = (tones[1] as Color).lerp(tones[2], t * 2.0 - 1.0)
		colors.append(tone)
	shapes.add_polygon(outline, colors)


static func _curve(from: Vector2, bend: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in CURVE_STEPS + 1:
		var t := float(step) / CURVE_STEPS
		points.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))
	return points


static func _arc(centre: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := maxi(4, roundi(absf(to - from) / TAU * CreatureShapes.DISC_STEPS))
	for step: int in steps + 1:
		points.append(centre + Vector2.from_angle(lerpf(from, to, float(step) / steps)) * radius)
	return points


static func _ellipse(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 12:
		var angle := TAU * i / 12
		points.append(centre + Vector2(cos(angle) * rx, sin(angle) * ry))
	return points


static func _same(color: Color, count: int) -> PackedColorArray:
	var colors := PackedColorArray()
	for i: int in count:
		colors.append(color)
	return colors
