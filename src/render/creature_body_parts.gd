## The drawers of the Body parts, such as fins, legs or a shell, by part id. A drawer is a
## Callable that CreaturePainter calls with (painter, behind, front, places, palette, part):
## it adds shapes to behind (under the trunk) or front (over it), at the places of the
## plan, such as places["legs"], and never asks which plan it is on. A higher tier makes a
## part more elaborate, never larger: more rays, joints, ridges or tips.
##
##   for entry: Dictionary in BodyParts.arranged(form.parts, places):
##       var part: Dictionary = entry["part"]
##       var drawer: Callable = BodyParts.drawers()[part["part"]]
##       drawer.call(painter, behind, front, entry["places"], palette, part)
extends RefCounted

const Kit := preload("res://src/render/creature_part_kit.gd")
const Limbs := preload("res://src/render/creature_limbs.gd")

const BODY_KIND := "body"
## Part id → the place of the plan it grows from.
const PLACE_OF := {
	"legs": "legs",
	"claws": "legs",
	"arms": "legs",
	"root_feet": "legs",
	"limb_pair": "legs",
	"tentacles": "legs",
	"hooks": "legs",
	"suckers": "legs",
	"flippers": "legs",
	"stilts": "legs",
	"pincers": "legs",
	"shell": "back",
	"spines": "back",
	"wings": "back",
	"crystal_plates": "back",
	"sail": "back",
	"fins": "flanks",
	"flaps": "flanks",
	"membrane": "flanks",
	"jet_siphon": "flanks",
	"tail": "tail",
	"spinneret": "tail",
	"coils": "tail",
	"club": "tail",
	"jaws": "head",
	"filter_combs": "head",
	"burrow_snout": "head",
	"auger": "head",
	"hide": "skin",
	"scales": "skin",
}
## The places in the order they draw, from the skin outward.
const DRAW_ORDER: Array[String] = ["skin", "back", "tail", "flanks", "legs", "head"]
const LIMBS := "legs"
const PAIRS := "pairs"
## Where fins and flippers point from their root: down and back.
const SWEEP := 2.3


## Part id → its drawer.
static func drawers() -> Dictionary:
	return {
		"legs": Limbs.legs,
		"claws": Limbs.claws,
		"arms": Limbs.arms,
		"root_feet": Limbs.root_feet,
		"limb_pair": Limbs.limb_pair,
		"tentacles": Limbs.tentacles,
		"hooks": Limbs.hooks,
		"suckers": Limbs.suckers,
		"flippers": Limbs.flippers,
		"stilts": Limbs.stilts,
		"pincers": Limbs.pincers,
		"shell": _shell,
		"spines": _spines,
		"wings": _wings,
		"crystal_plates": _crystal_plates,
		"sail": _sail,
		"fins": _fins,
		"flaps": _flaps,
		"membrane": _membrane,
		"jet_siphon": _jet_siphon,
		"tail": _tail,
		"spinneret": _spinneret,
		"coils": _coils,
		"club": _club,
		"jaws": _jaws,
		"filter_combs": _filter_combs,
		"burrow_snout": _burrow_snout,
		"auger": _auger,
		"hide": _hide,
		"scales": _scales,
	}


## The parts in drawing order, each {"part", "places"}. The caller passes each part only
## once. A fusion holds "base", the part of its first parent, and takes that part's place.
## Of the parts that grow from the legs, the one with the highest tier takes the feet that
## carry the body, and each other takes one pair of the plan's "pairs"; one with no pair
## left is not drawn. Every other part keeps all the places, after the Body parts.
static func arranged(parts: Array[Dictionary], places: Dictionary) -> Array[Dictionary]:
	var body: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for i: int in parts.size():
		var part: Dictionary = parts[i]
		if part["kind"] != BODY_KIND or not PLACE_OF.has(_placed_as(part)):
			others.append({"part": part, "places": places})
		else:
			body.append({"part": part, "order": i})
	var found: Array[Dictionary] = []
	for place: String in DRAW_ORDER:
		var here: Array[Dictionary] = []
		for entry: Dictionary in body:
			if PLACE_OF[_placed_as(entry["part"])] == place:
				here.append(entry)
		if place == LIMBS:
			found.append_array(_shared_limbs(here, places))
		else:
			for entry: Dictionary in here:
				found.append({"part": entry["part"], "places": places})
	found.append_array(others)
	return found


static func _placed_as(part: Dictionary) -> String:
	return part.get("base", part["part"])


static func _shared_limbs(limbs: Array[Dictionary], places: Dictionary) -> Array[Dictionary]:
	limbs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) > _rank(b))
	var pairs: Array = places.get(PAIRS, [])
	var found: Array[Dictionary] = []
	for i: int in limbs.size():
		var own := places
		if i > 0:
			var first := (i - 1) * 2
			if first + 1 >= pairs.size():
				break
			own = places.duplicate()
			own[LIMBS] = pairs.slice(first, first + 2)
		found.append({"part": limbs[i]["part"], "places": own})
	return found


static func _rank(entry: Dictionary) -> int:
	return int(entry["part"]["tier"]) * 1000 + int(entry["order"])


# --- Back ----------------------------------------------------------------------------


## A dome on each back spot, with more ribs and bands each tier and tufts of growth on top
## at Tier 5.
static func _shell(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var tones := Kit.shell_tones(palette, false)
	var line := Color(tones[2], Kit.LINE_ALPHA)
	for spot: Dictionary in places["back"]:
		var base: Vector2 = spot["at"]
		var rx: float = spot["size"]
		var ry := rx * 0.62
		var peak := rx * 0.08 if tier >= 3 else 0.0
		var outline: PackedVector2Array = painter.dome_outline(base.x, base.y, rx, ry, peak)
		Kit.paint(painter, front, outline, tones, int(rx * 0.6))
		var width := minf(2.6, rx * 0.15)
		var ribs := 1 + tier
		for i: int in ribs:
			var k := -0.7 + 1.4 * i / (ribs - 1.0)
			var rib: PackedVector2Array = painter.curve(
				Vector2(base.x + k * rx * 0.5, base.y - ry * (1 - absf(k) * 0.22)),
				Vector2(base.x + k * rx * 1.1, base.y - ry * 0.5),
				Vector2(base.x + k * rx * 1.22, base.y + 3)
			)
			front.add_stroke(rib, line, width)
		for b: int in floori(tier / 2.0):
			var height := ry * (0.3 + 0.25 * b)
			var band: PackedVector2Array = painter.curve(
				Vector2(base.x - rx * 0.9, base.y - height),
				Vector2(base.x, base.y - height - ry * 0.3),
				Vector2(base.x + rx * 0.9, base.y - height)
			)
			front.add_stroke(band, line, width)
		if tier >= 5:
			for i: int in 3:
				var tuft := base + Vector2(rx * (i - 1) * 0.4, -ry * (1.05 - absf(i - 1) * 0.1))
				front.add_disc(tuft, rx * 0.1, palette["light"], palette["base"])


## Spikes along the back, two more each tier, a second row from Tier 3, hollow tips from
## Tier 4.
static func _spines(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var tones := Kit.shell_tones(palette, false)
	for spot: Dictionary in places["back"]:
		var base: Vector2 = spot["at"]
		var size: float = spot["size"]
		var rows := 2 if tier >= 3 else 1
		for row: int in rows:
			var count := 3 + 2 * tier - row
			var length := size * (0.32 - 0.1 * row)
			for i: int in count:
				var angle := PI * (0.9 - 0.8 * i / (count - 1.0))
				var outward := Vector2(cos(angle), -sin(angle))
				var root := (
					base + Vector2(outward.x * size * 0.9, outward.y * size * (0.35 - 0.1 * row))
				)
				var across := outward.orthogonal() * size * 0.06
				var tip := root + outward * length
				var spike := PackedVector2Array([root - across, tip, root + across])
				front.add_polygon(spike, PackedColorArray([tones[2], tones[0], tones[2]]))
				if tier >= 4:
					front.add_disc(tip, size * 0.025, palette["light"], palette["light"])


## A pair of wings on the largest back spot, one more feather ray each tier and a row of
## coverts from Tier 3.
static func _wings(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot := Kit.largest(places["back"])
	var size: float = spot["size"]
	var root: Vector2 = spot["at"] + Vector2(0, -size * 0.3)
	var rays := 2 + tier
	var frill := 0.08 + 0.03 * tier
	var far: Dictionary = painter.fan(
		root + Vector2(-size * 0.15, -size * 0.05), -PI / 2 - 0.2, 1.1, size * 1.35, rays, frill
	)
	Kit.paint(painter, behind, far["outline"], Kit.fin_tones(palette, true))
	var near: Dictionary = painter.fan(root, -PI / 2 - 0.55, 1.2, size * 1.5, rays, frill)
	var tones := Kit.fin_tones(palette, false)
	Kit.paint(painter, front, near["outline"], tones)
	Kit.add_rays(front, near["rays"], Color(tones[2], Kit.LINE_ALPHA), 1.0)
	if tier >= 3:
		var coverts: Dictionary = painter.fan(root, -PI / 2 - 0.55, 1.1, size * 0.6, rays, 0.2)
		Kit.paint(painter, front, coverts["outline"], Kit.skin_tones(palette, false))


## Crystal shards along each back spot, one more each tier, with facets from Tier 2.
static func _crystal_plates(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var shell := Kit.shell_tones(palette, false)
	var tones: Array = [palette["glow"].lerp(shell[0], 0.5), shell[0], shell[2]]
	for spot: Dictionary in places["back"]:
		var base: Vector2 = spot["at"]
		var size: float = spot["size"]
		var count := 1 + tier
		for i: int in count:
			var angle := PI * (0.8 - 0.6 * i / (count - 1.0))
			var root := base + Vector2(cos(angle) * size * 0.75, -sin(angle) * size * 0.3)
			var up := Vector2(cos(angle) * 0.6, -1).normalized()
			var across := up.orthogonal() * size * 0.14
			var length := size * 0.42
			var shard := PackedVector2Array(
				[
					root - across,
					root - across + up * length * 0.7,
					root + up * length,
					root + across + up * length * 0.7,
					root + across
				]
			)
			Kit.paint(painter, front, shard, tones)
			if tier >= 2:
				var facet := PackedVector2Array(
					[root + up * length * 0.15, root + up * length * 0.9]
				)
				front.add_stroke(facet, Color(tones[0], Kit.LINE_ALPHA), 1.4)
			if tier >= 4:
				for side: float in [-0.5, 0.5]:
					var edge := PackedVector2Array(
						[root + across * side, root + across * side + up * length * 0.65]
					)
					front.add_stroke(edge, Color(tones[2], Kit.LINE_ALPHA), 1.2)


## A sail of skin along each back spot, held by one more ray each tier, with a bright
## warning band from Tier 4.
static func _sail(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var tones := Kit.fin_tones(palette, false)
	for spot: Dictionary in places["back"]:
		var base: Vector2 = spot["at"]
		var size: float = spot["size"]
		var rays := 2 + tier
		var roots := PackedVector2Array()
		var tops := PackedVector2Array()
		for i: int in rays + 1:
			var t := float(i) / rays
			var angle := PI * (0.85 - 0.7 * t)
			var root := base + Vector2(cos(angle) * size * 0.85, -sin(angle) * size * 0.3)
			roots.append(root)
			tops.append(root + Vector2(0, -size * 0.7 * (0.6 + 0.4 * sin(PI * t))))
		var outline := roots.duplicate()
		for i: int in range(rays, 0, -1):
			var dip := tops[i].lerp(tops[i - 1], 0.5) + Vector2(0, size * 0.08)
			var edge: PackedVector2Array = painter.curve(tops[i], dip, tops[i - 1])
			outline.append_array(edge.slice(0, -1))
		outline.append(tops[0])
		Kit.paint(painter, front, outline, tones)
		for i: int in rays + 1:
			var ray := PackedVector2Array([roots[i], tops[i]])
			front.add_stroke(ray, Color(tones[2], Kit.LINE_ALPHA), minf(2.0, size * 0.1))
		if tier >= 4:
			var band := PackedVector2Array()
			for i: int in rays + 1:
				band.append(roots[i].lerp(tops[i], 0.7))
			front.add_stroke(band, Color(palette["glow"], Kit.LINE_ALPHA), minf(3.0, size * 0.12))


# --- Flanks --------------------------------------------------------------------------


## A fin in the middle of the near flank and one at the front of the far flank, with one
## more ray each tier and glowing tips from Tier 3.
static func _fins(
	painter: RefCounted,
	behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spots := Kit.by_x(places["flanks"])
	var middle: Dictionary = spots[floori(spots.size() / 2.0)]
	for pair: Array in [[spots[-1], behind, true], [middle, front, false]]:
		var spot: Dictionary = pair[0]
		var shapes: RefCounted = pair[1]
		var tones := Kit.fin_tones(palette, pair[2])
		var size: float = spot["size"]
		var fin: Dictionary = painter.fan(
			spot["at"], SWEEP, 1.1, size * 5.0, 1 + tier, 0.08 + 0.03 * tier
		)
		Kit.paint(painter, shapes, fin["outline"], tones)
		if tier >= 2:
			Kit.add_rays(shapes, fin["rays"], Color(tones[2], Kit.LINE_ALPHA), 0.9)
		if tier >= 3:
			for ray: PackedVector2Array in fin["rays"]:
				shapes.add_disc(
					ray[1], 4.0, Color(palette["glow"], 0.75), Color(palette["glow"], 0.0)
				)
				shapes.add_disc(ray[1], 1.8, palette["glow"], palette["glow"])


## Loose skin hanging between the flank spots, scalloped below, with one more fold each
## tier and ribs from Tier 4.
static func _flaps(
	painter: RefCounted,
	behind: RefCounted,
	_front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spots := Kit.by_x(places["flanks"])
	var tones := Kit.skin_tones(palette, false)
	Kit.paint(painter, behind, Kit.strip(painter, spots, 2.4, 0.9), tones)
	Kit.folds(behind, spots, 2.4, tier, Color(tones[2], Kit.LINE_ALPHA), 1.4)
	if tier >= 4:
		Kit.folds(behind, spots, 2.4, spots.size() - 1, Color(tones[2], 0.8), 2.4)


## A thin web stretched taut between the flank spots, see-through, with one more vein each
## tier.
static func _membrane(
	painter: RefCounted,
	behind: RefCounted,
	_front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spots := Kit.by_x(places["flanks"])
	var fin: Array = palette["fin"]
	var outline := Kit.strip(painter, spots, 3.2, 0.0)
	behind.add_polygon(outline, Kit.flat_colors(outline.size(), Color(fin[0], 0.55)))
	Kit.folds(behind, spots, 3.2, tier + 1, Color(fin[1], 0.75), 1.2)


## A siphon at the back of the flanks, with one more ring each tier and a twin from Tier 4.
static func _jet_siphon(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spots := Kit.by_x(places["flanks"])
	var tones := Kit.skin_tones(palette, false)
	var count := 2 if tier >= 4 else 1
	for s: int in count:
		var spot: Dictionary = spots[s]
		var size: float = spot["size"]
		var root: Vector2 = spot["at"]
		var along := Vector2.from_angle(PI * 0.9)
		var end := root + along * size * 3.2
		var knots: Array[Vector3] = [
			Vector3(root.x, root.y, size * 0.9),
			Vector3(root.lerp(end, 0.5).x, root.lerp(end, 0.5).y, size * 0.75),
			Vector3(end.x, end.y, size * 0.7)
		]
		Kit.paint(painter, front, painter.tube_outline(knots), tones)
		front.add_disc(end, size * 0.45, tones[2], tones[1])
		var across := along.orthogonal() * size * 0.8
		for i: int in tier:
			var ring_at := root.lerp(end, 0.3 + 0.6 * i / maxf(tier, 1))
			var ring := PackedVector2Array([ring_at - across, ring_at + across])
			front.add_stroke(ring, Color(tones[2], Kit.LINE_ALPHA), 1.4)


# --- Tail ----------------------------------------------------------------------------


## A tail that curves away, with one more ring each tier above the first, a hooked tip
## from Tier 4 and a tuft at Tier 5.
static func _tail(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["tail"][0]
	var size: float = spot["size"]
	var tones := Kit.skin_tones(palette, false)
	var knots := Kit.curl(spot, size * 7.0, size * 1.5, 0.9, 0.8, 0.12)
	Kit.paint(painter, front, painter.tube_outline(knots), tones)
	for i: int in tier - 1:
		var k := knots[1 + i % (knots.size() - 2)]
		var ring_at := Vector2(k.x, k.y)
		front.add_disc(ring_at, k.z * 0.5, Color(tones[2], 0.4), Color(tones[2], 0.0))
	var tip := Kit.end(knots)
	if tier >= 4:
		var side := Kit.ahead(Kit.start(knots), tip)
		Kit.paint(painter, front, Kit.hook(tip, size / 10.0, side), Kit.claw_tones(false))
	if tier >= 5:
		var tuft: Dictionary = painter.fan(tip, PI / 2, 1.4, size * 1.6, 4, 0.2)
		Kit.paint(painter, front, tuft["outline"], Kit.fin_tones(palette, false))


## A spinneret that trails one more thread each tier, knotted into a net from Tier 3 and
## a dome at Tier 5.
static func _spinneret(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["tail"][0]
	var size: float = spot["size"]
	var dir: float = spot["dir"]
	var root: Vector2 = spot["at"]
	var tip := root + Vector2.from_angle(dir) * size * 1.6
	var knots: Array[Vector3] = [
		Vector3(root.x, root.y, size * 0.8), Vector3(tip.x, tip.y, size * 0.35)
	]
	Kit.paint(painter, front, painter.tube_outline(knots), Kit.skin_tones(palette, false))
	var silk := Color(palette["light"], 0.7)
	var ends := PackedVector2Array()
	for i: int in tier:
		var end := tip + Vector2.from_angle(dir + 0.3 + 0.3 * i) * size * 6.0
		ends.append(end)
		var thread: PackedVector2Array = painter.curve(
			tip, tip.lerp(end, 0.5) + Vector2(0, size), end
		)
		front.add_stroke(thread, silk, 1.4)
	if tier >= 3:
		for i: int in tier - 1:
			var knot := PackedVector2Array([tip.lerp(ends[i], 0.6), tip.lerp(ends[i + 1], 0.6)])
			front.add_stroke(knot, silk, 1.1)
	if tier >= 5:
		var dome: PackedVector2Array = painter.curve(
			ends[0], tip + Vector2(0, -size * 3.0), ends[-1]
		)
		front.add_stroke(dome, silk, 1.2)


## A body drawn out into coils, one more turn each tier.
static func _coils(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["tail"][0]
	var size: float = spot["size"]
	var dir: float = spot["dir"]
	var root: Vector2 = spot["at"]
	var tones := Kit.skin_tones(palette, false)
	var centre := root + Vector2.from_angle(dir) * size * 2.6
	var steps := 12 * tier
	var path := PackedVector2Array([root])
	for i: int in steps + 1:
		var t := float(i) / steps
		var angle := dir + PI + TAU * tier * 0.5 * t
		path.append(centre + Vector2.from_angle(angle) * size * lerpf(2.4, 0.5, t))
	for i: int in path.size() - 1:
		var t := float(i) / path.size()
		var piece := PackedVector2Array([path[i], path[i + 1]])
		front.add_stroke(piece, tones[2], size * lerpf(1.3, 0.4, t))
		front.add_stroke(piece, tones[1], size * lerpf(0.9, 0.25, t))
	var glint := painter.curve(path[1], path[2], path[3]) as PackedVector2Array
	front.add_stroke(glint, Color(tones[0], Kit.LINE_ALPHA), maxf(1.2, size * 0.2))


## A tail that ends in a club, with one more ridge each tier above the first and spikes
## from Tier 4.
static func _club(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["tail"][0]
	var size: float = spot["size"]
	var knots := Kit.curl(spot, size * 3.5, size * 0.6, 0.5, 0.7, 0.45)
	Kit.paint(painter, front, painter.tube_outline(knots), Kit.skin_tones(palette, false))
	var knob := Kit.end(knots)
	var radius := size * 1.1
	var tones := Kit.shell_tones(palette, false)
	if tier >= 4:
		var count := 3 * (tier - 3)
		for i: int in count:
			var out := Vector2.from_angle(TAU * i / count)
			var across := out.orthogonal() * size * 0.25
			var spike := PackedVector2Array(
				[
					knob + out * radius * 0.8 - across,
					knob + out * radius * 1.6,
					knob + out * radius * 0.8 + across
				]
			)
			front.add_polygon(spike, PackedColorArray([tones[2], Kit.CLAW[0], tones[2]]))
	Kit.paint(painter, front, Kit.oval(knob, radius, radius * 0.85), tones)
	for i: int in tier - 1:
		var x := -0.5 + 1.0 * i / maxf(tier - 2, 1)
		var ridge: PackedVector2Array = painter.curve(
			knob + Vector2(x * radius, -radius * 0.8),
			knob + Vector2(x * radius * 1.3, 0),
			knob + Vector2(x * radius, radius * 0.8)
		)
		front.add_stroke(ridge, Color(tones[2], Kit.LINE_ALPHA), 1.4)


# --- Head ----------------------------------------------------------------------------


## A lower jaw with one more tooth each tier, a second row from Tier 4 and fangs at Tier 5.
static func _jaws(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["head"][0]
	var frame := Kit.frame_of(spot)
	var jaw := (
		frame
		* PackedVector2Array(
			[
				Vector2(0.1, 0.35),
				Vector2(0.95, 0.25),
				Vector2(1.08, 0.42),
				Vector2(0.75, 0.72),
				Vector2(0.2, 0.68)
			]
		)
	)
	Kit.paint(painter, front, jaw, Kit.skin_tones(palette, false))
	var rows := 2 if tier >= 4 else 1
	for row: int in rows:
		var count := 1 + tier - row
		for i: int in count:
			var x := 0.35 + 0.6 * i / maxf(count - 1, 1)
			var y := 0.3 + 0.12 * row
			Kit.add_tooth(front, frame, Vector2(x, y), -1.0, 0.1 - 0.03 * row)
	if tier >= 5:
		for x: float in [0.55, 0.9]:
			Kit.add_tooth(front, frame, Vector2(x, 0.15), 1.0, 0.18)


## Combs hanging below the mouth, two more teeth each tier, a cross bar from Tier 3 and a
## second row from Tier 4.
static func _filter_combs(
	_painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	_palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["head"][0]
	var frame := Kit.frame_of(spot)
	var width := maxf(1.2, float(spot["size"]) * 0.06)
	var rows := 2 if tier >= 4 else 1
	for row: int in rows:
		var count := 3 + 2 * tier
		var top := 0.5 + 0.1 * row
		front.add_stroke(
			frame * PackedVector2Array([Vector2(0.25, top), Vector2(1.0, top - 0.08)]),
			Kit.CLAW[2],
			width * 1.5
		)
		for i: int in count:
			var x := 0.27 + 0.7 * i / (count - 1.0)
			var y := top - 0.08 * (x - 0.25) / 0.75
			var tooth := frame * PackedVector2Array([Vector2(x, y), Vector2(x - 0.04, y + 0.55)])
			front.add_stroke(tooth, Color(Kit.CLAW[0], 0.85), width)
	if tier >= 3:
		var bar := frame * PackedVector2Array([Vector2(0.23, 0.8), Vector2(0.95, 0.72)])
		front.add_stroke(bar, Color(Kit.CLAW[2], 0.8), width)


## A snout pushed forward, with one more ridge each tier and a shovel lip from Tier 2.
static func _burrow_snout(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["head"][0]
	var frame := Kit.frame_of(spot)
	var tones := Kit.shell_tones(palette, false)
	var snout := (
		frame
		* PackedVector2Array(
			[
				Vector2(0.55, -0.45),
				Vector2(1.2, -0.3),
				Vector2(1.55, -0.1),
				Vector2(1.55, 0.25),
				Vector2(1.2, 0.4),
				Vector2(0.6, 0.5)
			]
		)
	)
	Kit.paint(painter, front, snout, tones)
	for i: int in tier:
		var x := 0.7 + 0.75 * i / maxf(tier - 1, 1)
		var ridge := frame * PackedVector2Array([Vector2(x, -0.35), Vector2(x + 0.05, 0.4)])
		front.add_stroke(ridge, Color(tones[2], Kit.LINE_ALPHA), 1.6)
	if tier >= 2:
		var lip := (
			frame
			* PackedVector2Array(
				[Vector2(1.5, -0.2), Vector2(1.8, -0.05), Vector2(1.8, 0.2), Vector2(1.5, 0.3)]
			)
		)
		Kit.paint(painter, front, lip, Kit.claw_tones(false))


## A spiked cone on the brow, wound with one more spiral each tier.
static func _auger(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["head"][0]
	var frame := Kit.frame_of(spot)
	var base := Vector2(0.3, -0.8)
	var up := Vector2(0.45, -1).normalized()
	var across := up.orthogonal() * 0.28
	var tip := base + up * 1.3
	var cone := frame * PackedVector2Array([base - across, tip, base + across])
	var tones := Kit.claw_tones(false)
	Kit.paint(painter, front, cone, tones)
	for i: int in tier:
		var t := (i + 0.5) / tier
		var at := base.lerp(tip, t * 0.9)
		var half := across * (1.0 - t * 0.9)
		var turn := frame * PackedVector2Array([at - half, at + half + up * 0.12])
		front.add_stroke(turn, Color(palette["dark"], Kit.LINE_ALPHA), 1.4)


# --- Skin ----------------------------------------------------------------------------


## A hide over the whole trunk: patches, then folds from Tier 2, light on the folds from
## Tier 3, scutes from Tier 4 and a healing glow at Tier 5.
static func _hide(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["skin"][0]
	var size: float = spot["size"]
	var outline: PackedVector2Array = painter.trunk
	var light: Color = palette["light"]
	var dark: Color = palette["dark"]
	for cell: Vector2 in Kit.grid(spot, size / 3.5):
		var step := size / 3.5
		if not Geometry2D.is_point_in_polygon(cell, outline):
			continue
		front.add_disc(cell, step * 0.3, Color(light, 0.22), Color(light, 0.0))
		var fold: PackedVector2Array = painter.curve(
			cell + Vector2(-step * 0.4, 0),
			cell + Vector2(0, step * 0.25),
			cell + Vector2(step * 0.4, 0)
		)
		var inside := (
			Geometry2D.is_point_in_polygon(fold[0], outline)
			and Geometry2D.is_point_in_polygon(fold[-1], outline)
		)
		if tier >= 2 and inside:
			front.add_stroke(fold, Color(dark, 0.3), 2.2)
		if tier >= 3 and inside:
			front.add_stroke(Kit.moved(fold, Vector2(0, -2.0)), Color(light, 0.3), 1.4)
		if tier >= 4 and inside:
			var scute := PackedVector2Array(
				[
					cell + Vector2(-step * 0.3, -step * 0.2),
					cell + Vector2(0, -step * 0.35),
					cell + Vector2(step * 0.3, -step * 0.2)
				]
			)
			front.add_stroke(scute, Color(dark, 0.25), 1.4)
		if tier >= 5:
			front.add_disc(
				cell, step * 0.08, Color(palette["glow"], 0.6), Color(palette["glow"], 0.0)
			)


## Scales over the whole trunk, smaller and more each tier, with glints from Tier 3 and
## rows of a second colour from Tier 4.
static func _scales(
	painter: RefCounted,
	_behind: RefCounted,
	front: RefCounted,
	places: Dictionary,
	palette: Dictionary,
	part: Dictionary
) -> void:
	var tier: int = part["tier"]
	var spot: Dictionary = places["skin"][0]
	var size: float = spot["size"]
	var step := size / (3.0 + 1.5 * tier)
	var outline: PackedVector2Array = painter.trunk
	var shell: Array = palette["shell"]
	var row_height := step * 0.7
	var top: float = spot["at"].y - size * 0.8
	for cell: Vector2 in Kit.grid(spot, step):
		var scale := PackedVector2Array(
			painter.curve(
				cell + Vector2(-step * 0.45, 0),
				cell + Vector2(0, step * 0.6),
				cell + Vector2(step * 0.45, 0)
			)
		)
		var inside := (
			Geometry2D.is_point_in_polygon(scale[0], outline)
			and Geometry2D.is_point_in_polygon(scale[-1], outline)
		)
		if not inside:
			continue
		var row := roundi((cell.y - top) / row_height)
		var tone: Color = shell[2] if tier >= 4 and row % 2 == 1 else palette["dark"]
		front.add_stroke(scale, Color(tone, 0.35), 1.6)
		if tier >= 3 and row % 3 == 0:
			front.add_disc(
				cell + Vector2(0, step * 0.2),
				step * 0.12,
				Color(palette["light"], 0.6),
				Color(palette["light"], 0.0)
			)
