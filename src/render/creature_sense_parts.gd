## The drawers of the Senses parts, such as eyes or feelers, by part id. A drawer has the
## shape that creature_body_parts.gd describes. Every part but the eyes draws larger than
## its place and in bold strokes, so the first Senses trait shows at first glance. Its size
## is the same at every tier: a higher tier makes a part more elaborate, not bigger, with
## more rings, facets, joints, tips or pores, as data/trait_words.json's looks describe the
## five tiers. The eye is the sketch's eye().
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
## How much larger than its place a part that is not an eye draws, and the least size it
## draws at on a head and on a flank, so a small head or flank still shows it.
const PART_GROWTH := 1.8
const MIN_PART_SIZE := 44.0
const MIN_FLANK_PART_SIZE := 12.0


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
		var size := _part_size(spot, MIN_PART_SIZE)
		var root := _forward_point(spot, 0.6)
		var count := tier + 1
		for i: int in count:
			# Half of them splay up, half down, none straight ahead, so they stay in view.
			var side := -1.0 if i % 2 == 0 else 1.0
			var splay := 0.85 + 0.5 * floorf(i / 2.0) / maxf(1.0, ceilf(count / 2.0) - 1.0)
			var angle: float = spot["dir"] + side * splay
			var bend := root + Vector2.from_angle(angle) * size * 0.65
			var tip := root + Vector2.from_angle(angle + 0.3) * size * 1.25
			front.add_stroke(_curve(root, bend, tip), color, 3.2)
			if tier >= 4:
				front.add_disc(tip, 3.6, color, color)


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
		var size := _part_size(spot, MIN_PART_SIZE)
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
				2.8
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
		var size := _part_size(spot, MIN_PART_SIZE)
		var root := _brow_point(spot, 0.7)
		for lean: float in [-0.6, -0.1, 0.4]:
			var angle := _brow(spot) + lean
			var tip := root + Vector2.from_angle(angle) * size * 1.05
			var bend := root + Vector2.from_angle(angle - 0.25) * size * 0.7
			var stem := _curve(root, bend, tip)
			front.add_stroke(stem, Color(fin[1], 0.85), 3.6)
			for barb: int in tier + 1:
				var t := (barb + 1.0) / (tier + 2.0)
				var base := root.lerp(bend, t).lerp(bend.lerp(tip, t), t)
				var along := (bend - root).lerp(tip - bend, t).normalized()
				for side: float in [-1.0, 1.0]:
					var out := (-along + along.orthogonal() * side).normalized() * size * 0.22
					front.add_stroke(
						PackedVector2Array([base, base + out]), Color(fin[0], 0.85), 2.4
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
		var size := _part_size(spot, MIN_PART_SIZE)
		var angle := _brow(spot) - 0.7
		var root: Vector2 = (
			spot["at"] + Vector2.from_angle(_brow(spot) - 0.5) * float(spot["size"]) * 0.6
		)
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
				line.slice(1, CURVE_STEPS), Color(palette[CreaturePalettes.DARK], 0.45), 2.8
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
		var size := _part_size(spot, MIN_PART_SIZE)
		var angle: float = spot["dir"] + 0.45
		var root: Vector2 = (
			spot["at"] + Vector2.from_angle(spot["dir"] + 0.55) * float(spot["size"]) * 0.8
		)
		var bend := root + Vector2.from_angle(angle - 0.3) * size * 0.5
		var end := root + Vector2.from_angle(angle) * size * 0.9
		front.add_stroke(_curve(root, bend, end), color, 6.0)
		var tips := tier + 1
		for i: int in tips:
			var fork := angle + lerpf(-0.5, 0.5, float(i) / (tips - 1))
			var tip := end + Vector2.from_angle(fork) * size * 0.25
			front.add_stroke(PackedVector2Array([end, tip]), color, 3.2)


## Round glowing pits on the snout, each with a dark rim and a soft halo; one more pit each
## tier, a second row from tier 4.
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
		var size := _part_size(spot, MIN_PART_SIZE)
		# The row keeps its length: more pits each tier are smaller and closer together.
		var gap := size * 0.62 / (tier + 1)
		var pit_size := minf(size * 0.13, gap * 0.42)
		var back := Vector2.from_angle(float(spot["dir"]) + PI)
		var below := back.orthogonal()
		if below.y < 0.0:
			below = -below
		var rows := 2 if tier >= 4 else 1
		for row: int in rows:
			var count := tier + 1 - row * 2
			var first := _forward_point(spot, 0.7) + below * gap * row
			for i: int in count:
				var pit := first + back * gap * (i + row * 0.5)
				front.add_disc(pit, pit_size * 2.0, Color(glow, 0.45), Color(glow, 0.0))
				front.add_disc(pit, pit_size, dark, dark)
				front.add_disc(pit, pit_size * 0.65, glow, Color(glow, 0.8))


## Solid crescents of sound that leave the snout, each larger and fainter than the one
## before; one more crescent each tier.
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
		var size := _part_size(spot, MIN_PART_SIZE)
		var dir: float = spot["dir"]
		var centre := _forward_point(spot, 0.9)
		# A lone crescent is thick; several are thinner, with a gap between each two.
		var thickness := size * (0.28 if tier == 1 else 0.14)
		for k: int in tier:
			var radius := size * (0.7 + 0.2 * k)
			var alpha := 0.9 - 0.12 * k
			var crescent := _crescent(centre, radius, thickness, dir, 0.9)
			front.add_polygon(crescent, _same(Color(light, alpha), crescent.size()))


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
		var size := _part_size(spot, MIN_PART_SIZE)
		var angle := _brow(spot) + 0.05
		var across := Vector2.from_angle(angle).orthogonal() * size * 0.18
		for side: int in 2:
			var shapes: RefCounted = front if side == 0 else behind
			var tone := Color(palette[CreaturePalettes.DARK], 1.0 if side == 0 else 0.7)
			var root := _brow_point(spot, 0.7) + across * side
			var bend := root + Vector2.from_angle(angle - 0.35) * size * 0.6
			var tip := root + Vector2.from_angle(angle + 0.15) * size * 1.1
			var line := _curve(root, bend, tip)
			shapes.add_stroke(line, tone, 3.6)
			for joint: int in range(1, tier):
				var knob := line[roundi(float(joint) / tier * CURVE_STEPS)]
				shapes.add_disc(knob, 3.6, tone, tone)
			shapes.add_disc(tip, 6.0, fin[0], fin[1])
			if tier == MAX_TIER:
				for i: int in range(2, CURVE_STEPS):
					var out := (line[i] - line[i - 1]).normalized().orthogonal() * size * 0.15
					shapes.add_stroke(PackedVector2Array([line[i], line[i] + out]), tone, 2.0)


## Wide nostrils on a raised pad at the snout, with curled wisps of scent in front of
## them; one more nostril and wisp each tier.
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
		var size := _part_size(spot, MIN_PART_SIZE)
		var forward := Vector2.from_angle(spot["dir"])
		var across := forward.orthogonal()
		var snout := _forward_point(spot, 0.85)
		var pad := _ellipse(Vector2.ZERO, size * 0.22, size * 0.36)
		for i: int in pad.size():
			pad[i] = snout + pad[i].rotated(forward.angle())
		front.add_polygon(pad, _same(light, pad.size()))
		var nostrils := tier + 1
		for i: int in nostrils:
			var shift := (i - (nostrils - 1) / 2.0) / nostrils * 0.5
			var nostril := snout + across * size * shift
			var hole := _ellipse(Vector2.ZERO, size * 0.06, size * 0.1 / nostrils * 2.0)
			for j: int in hole.size():
				hole[j] = nostril + hole[j].rotated(forward.angle())
			front.add_polygon(hole, _same(dark, hole.size()))
			var from := nostril + forward * size * 0.3
			var wisp := _curve(
				from, from + (forward - across) * size * 0.25, from + forward * size * 0.4
			)
			wisp.append_array(
				(
					_curve(
						wisp[CURVE_STEPS],
						wisp[CURVE_STEPS] + across * size * 0.2,
						from + forward * size * 0.55
					)
					. slice(1)
				)
			)
			front.add_stroke(wisp, Color(light, 0.8), 3.0)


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
		var size := _part_size(spot, MIN_PART_SIZE)
		var crest := CreaturePainter.fan(
			_brow_point(spot, 0.6), _brow(spot), 1.1, size, tier + 2, 0.12
		)
		_paint(behind, crest["outline"], tones)
		for ray: PackedVector2Array in crest["rays"]:
			behind.add_stroke(ray, Color(fin[1], 0.5), 2.4)


## A two-coloured lens on the brow, a glowing pole and a dark one, with field lines around
## it; one more pair of field lines each tier.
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
	var glow: Color = palette[CreaturePalettes.GLOW]
	for spot: Dictionary in places["head"]:
		var size := _part_size(spot, MIN_PART_SIZE)
		var centre := _brow_point(spot, 0.4)
		var up := Vector2.from_angle(_brow(spot))
		var half := size * 0.36
		var across := up.orthogonal() * size * 0.2
		for pole: float in [1.0, -1.0]:
			var tip := centre + up * half * pole
			var lens := _curve(centre - across, tip - across * 0.1, tip)
			lens.append_array(_curve(tip, tip + across * 0.1, centre + across).slice(1))
			front.add_polygon(lens, _same(glow if pole > 0.0 else dark, lens.size()))
		for loop: int in tier:
			var reach := size * (0.3 + 0.12 * loop)
			for side: float in [-1.0, 1.0]:
				var line := _curve(
					centre + up * half,
					centre + up.orthogonal() * side * reach * 2.0,
					centre - up * half
				)
				front.add_stroke(line, Color(dark, 0.5), 2.0)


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
		var size := _part_size(spot, MIN_PART_SIZE)
		var centre := _brow_point(spot, 0.5)
		front.add_disc(centre, size * 0.42, Color(glow, 0.45), Color(glow, 0.0))
		var ring := _arc(centre, size * 0.14, 0.0, TAU)
		front.add_stroke(ring, CreaturePainter.RIM_LIGHT, 3.6)
		var rays := tier + 1
		for i: int in rays:
			var out := Vector2.from_angle(_brow(spot) + TAU * i / rays)
			front.add_stroke(
				PackedVector2Array([centre + out * size * 0.19, centre + out * size * 0.28]),
				Color(glow, 0.9),
				2.8
			)


## Zigzag bolts off each flank place, over a glow; one more bolt each tier.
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
		var size := _part_size(spot, MIN_FLANK_PART_SIZE)
		front.add_disc(pore, size * 0.9, Color(glow, 0.45), Color(glow, 0.0))
		front.add_disc(pore, size * 0.25, dark, dark)
		for i: int in tier:
			var bolt := _bolt(pore, Vector2.from_angle(-PI / 2 + TAU * i / tier), size)
			front.add_polygon(bolt, _same(glow, bolt.size()))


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
		var size := _part_size(spot, MIN_FLANK_PART_SIZE)
		front.add_disc(centre, size * 0.8, Color(glow, 0.5), Color(glow, 0.0))
		front.add_disc(centre, size * 0.3, glow, Color(glow, 0.8))
		for ring: int in range(1, tier):
			var radius := size * (0.3 + 0.1 * ring)
			front.add_stroke(_arc(centre, radius, 0.0, TAU), Color(glow, 0.45), 1.8)


## A light band along the flank places, with more round pores on it each tier.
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
	var light: Color = palette[CreaturePalettes.LIGHT]
	var spots: Array = places["flanks"]
	for i: int in spots.size() - 1:
		var from: Vector2 = spots[i]["at"]
		var to: Vector2 = spots[i + 1]["at"]
		# A plan with flanks on two sides, such as the star, has a gap between them.
		if from.distance_to(to) > maxf(spots[i]["size"], spots[i + 1]["size"]) * LINE_GAP:
			continue
		var width := (
			minf(
				_part_size(spots[i], MIN_FLANK_PART_SIZE),
				_part_size(spots[i + 1], MIN_FLANK_PART_SIZE)
			)
			* 0.5
		)
		front.add_stroke(PackedVector2Array([from, to]), Color(light, 0.85), width)
		for pore: int in tier:
			var pore_at := from.lerp(to, (pore + 0.5) / tier)
			front.add_disc(pore_at, width * 0.3, Color(dark, 0.85), Color(dark, 0.85))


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
			pads.append({"at": foot, "size": leg["size"] * 0.8 * PART_GROWTH, "far": leg["far"]})
	else:
		for belly: Dictionary in places["belly"]:
			for side: float in [-0.5, 0.0, 0.5]:
				var under: Vector2 = belly["at"] + Vector2(belly["size"] * side, 0.0)
				pads.append({"at": under, "size": 7.0 * PART_GROWTH, "far": false})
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
				PackedVector2Array([top, top + Vector2(0, size * 0.5)]), Color(light, 0.5), 2.0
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


## The size a part that is not an eye draws at on spot: larger than the spot, at least
## least.
static func _part_size(spot: Dictionary, least: float) -> float:
	return maxf(float(spot["size"]) * PART_GROWTH, least)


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


## The outline of a zigzag bolt from near pore out along out, wide at its root and sharp
## at its tip.
static func _bolt(pore: Vector2, out: Vector2, size: float) -> PackedVector2Array:
	var side := out.orthogonal()
	var path: Array[Vector2] = [
		pore + out * size * 0.3,
		pore + out * size * 0.55 + side * size * 0.15,
		pore + out * size * 0.7 - side * size * 0.1,
		pore + out * size * 1.0,
	]
	var widths: Array[float] = [0.12, 0.1, 0.08, 0.0]
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i: int in path.size():
		var along := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var normal := along.normalized().orthogonal() * size * widths[i]
		left.append(path[i] + normal)
		right.append(path[i] - normal)
	right.reverse()
	left.append_array(right.slice(1))
	return left


## A crescent on the circle of radius around centre, facing dir, spread radians to each
## side: thickest, at thickness, in the middle and sharp at both tips.
static func _crescent(
	centre: Vector2, radius: float, thickness: float, dir: float, spread: float
) -> PackedVector2Array:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for step: int in CURVE_STEPS * 2 + 1:
		var t := float(step) / (CURVE_STEPS * 2)
		var out := Vector2.from_angle(dir + lerpf(-spread, spread, t))
		outer.append(centre + out * radius)
		inner.append(centre + out * (radius - thickness * sin(PI * t)))
	inner.reverse()
	outer.append_array(inner.slice(1, inner.size() - 1))
	return outer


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
