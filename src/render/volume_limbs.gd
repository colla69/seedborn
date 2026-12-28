## The new creature's legs, arms, fins, wings and what grows on the back of a crawler,
## from build() of Beast in research/evolution-sketch.html.
##
##   VolumeLimbs.add_legs(sculpt)
##   VolumeLimbs.add_arms(sculpt)
##   VolumeLimbs.add_back(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const FEATHER := Color("dff4f2")
const ANTLER := Color("c9a77a")
const SUCKER := Color("ffd9c4")
const STAFF_LIGHT := Color("ffe27a")
const TREE_TRUNK := Color("6b4a30")
const TREE_TOP := Color("3f7d4c")
## Where a walker's legs meet the body, and where its feet stand: x at the hip, x at the foot.
const WALKER_LEGS: Array[Vector2] = [Vector2(0.3, 0.36), Vector2(-0.4, -0.42)]
## Around the trunk of a star or a bell, the angles of its legs.
const ROUND_LEGS := [0.55, 1.95, 3.14]
const RISEN_STAR_LEGS := [1.35, 2.5, 3.14]
const COIL_LEGS := [0.38, 0.1, -0.18, -0.46, -1.2]
const RISEN_COIL_LEGS := [0.1, -0.18, -0.46, -1.2]
## Where each spider leg meets the body (x) and where its foot lands (y), front pair first.
const SPIDER_LEGS: Array[Vector2] = [
	Vector2(0.3, 0.92), Vector2(0.1, 0.36), Vector2(-0.12, -0.34), Vector2(-0.34, -1)
]
const KNUCKLE_WALK := "knuckle_walk"
const TOOL_HANDS := "tool_hands"
## The traits that hold a hand: they lift the arms of a walker that stands, or of any other
## body that rises.
const HANDS: Array[String] = [KNUCKLE_WALK, TOOL_HANDS]
const QUILLS := 26
## Where the second arm of a risen star, bell or coil sits, from the front shoulder.
const BACK_SHOULDER := Vector3(-0.28, 0.02, 0.1)
## How far the lit staff reaches above the fist that holds it.
const STAFF_ABOVE_FIST := 0.82


static func add_legs(s: VolumeSculpt) -> void:
	s.use("")
	if s.eight_legs:
		add_eight_legs(s)
	elif s.stands:
		_add_ape_legs(s)
	elif s.is_round:
		_add_round_legs(s)
	elif s.is_coil:
		_add_coil_legs(s)
	elif s.has_fins:
		_add_walker_fins(s)
	else:
		_add_walker_legs(s)
	if s.has("gliding_fins") and not s.is_round:
		add_gliding_flank(s)


## Gliding Fins on a walker or a coil: a membrane along the flank, from the front leg back.
static func add_gliding_flank(s: VolumeSculpt) -> void:
	var a := Vector3(0.36, s.y(0.78), 0.3)
	var b := Vector3(-0.48, s.y(0.76), 0.3)
	var c := Vector3(0.2, s.y(0.42), 0.86)
	var d := Vector3(-0.52, s.y(0.4), 0.8)
	s.triangle(a, b, c, 0.016, VolumeSculpt.ACCENT, 0.04)
	s.triangle(b, c, d, 0.016)
	s.cap(a, c, 0.05, 0.02, s.skin, 0.04)
	s.cap(b, d, 0.05, 0.02, s.skin, 0.04)


## The arms a star, a bell or a coil lifts as the hands path rises, then the pincers and
## the sucker arms. Knuckle Walk reaches with one arm, Upright Walk lifts both, and Tool
## Hands holds the walker's lit staff in the front hand. With limbs apart, the arms rise
## only when the front holds Knuckle Walk or Tool Hands.
static func add_arms(s: VolumeSculpt) -> void:
	var lifts := not s.limbs_apart or HANDS.has(s.front)
	if s.rise > 0 and not s.stands and lifts:
		s.use("")
		var a := Vector3(0.34, s.centre_y - 0.05, 0.3)
		if s.is_coil:
			a = Vector3(0.5, s.y(1.32), 0.22)
		elif s.is_bell:
			a = Vector3(0.4, s.centre_y - 0.1, 0.36)
		if s.rise == 1:
			_add_arm(s, a, Vector3(0.16, -0.32, 0.24), Vector3(0.52, -0.16, 0.2))
			add_hand(s, a + Vector3(0.52, -0.16, 0.2), Vector2(0.85, 0.5), 0.95)
		else:
			_add_raised_arm(s, a + BACK_SHOULDER)
		if s.rise == 2:
			_add_raised_arm(s, a)
		elif s.rise > 2:
			var fist := a + Vector3(0.5, 0.04, -0.22)
			_add_arm(s, a, Vector3(0.2, -0.18, 0.06), fist - a)
			_add_fist_on_staff(s, fist)
	s.use("arms")
	if s.has("pincers"):
		s.curve(
			[
				Vector3(0.44, s.y(0.74), 0.24),
				Vector3(0.7, s.y(0.52), 0.5),
				Vector3(0.96, s.y(0.74), 0.56)
			],
			0.085,
			0.065,
			s.skin,
			0.05,
			VolumeSculpt.FLESH,
			4
		)
		s.ellipsoid(
			Vector3(1.06, s.y(0.86), 0.56),
			Vector3(0.18, 0.14, 0.1),
			VolumeSculpt.ACCENT,
			0.03,
			VolumeSculpt.HORNY,
			0.7
		)
		s.curve(
			[
				Vector3(1.12, s.y(0.94), 0.56),
				Vector3(1.2, s.y(1.2), 0.56),
				Vector3(1.4, s.y(1.2), 0.56)
			],
			0.085,
			0.012,
			VolumeSculpt.ACCENT,
			0.02,
			VolumeSculpt.HORNY,
			5
		)
		s.curve(
			[
				Vector3(1.16, s.y(0.88), 0.56),
				Vector3(1.42, s.y(0.92), 0.56),
				Vector3(1.46, s.y(1.12), 0.56)
			],
			0.07,
			0.012,
			VolumeSculpt.ACCENT,
			0.02,
			VolumeSculpt.HORNY,
			5
		)
	if s.has("sucker_arms"):
		if not s.stands:
			s.use("")
		_add_sucker_arm(s)
	s.use("")


## The quills, the wings and the great horns.
static func add_back(s: VolumeSculpt, top: float) -> void:
	s.use("back")
	if s.has("quills"):
		_add_quills(s)
	if s.has("four_wings"):
		for wing: Vector3 in [Vector3(0.18, 1, 0), Vector3(-0.16, 0.86, 0.35)]:
			var x := wing.x
			var size := wing.y
			s.ellipsoid(
				Vector3(x - 0.22 * size, s.y(top + 0.26 * size), 0.44 * size),
				Vector3(0.44 * size, 0.17 * size, 0.02),
				FEATHER,
				0.01,
				VolumeSculpt.MEMBRANE,
				-0.75 - wing.z * 0.3,
				0.65
			)
			s.cap(
				Vector3(x, s.y(1.04), 0.12),
				Vector3(x - 0.46 * size, s.y(top + 0.52 * size), 0.62 * size),
				0.03,
				0.01,
				s.dark,
				0.02
			)
	if s.has("sky_wings"):
		_add_sky_wings(s)
	s.use("")
	if s.has("great_horns"):
		var beam: Array[Vector3] = [
			s.on_head(-0.04, 0.24, 0.12),
			s.on_head(-0.2, 0.5, 0.3),
			s.on_head(-0.14, 0.72, 0.42),
			s.on_head(0.04, 0.88, 0.46)
		]
		s.curve(beam, 0.055, 0.016, ANTLER, 0.02, VolumeSculpt.HORNY, 7)
		var tines: Array[Vector3] = [
			s.on_head(-0.18, 0.5, 0.3),
			s.on_head(0.08, 0.64, 0.36),
			s.on_head(-0.18, 0.62, 0.38),
			s.on_head(-0.42, 0.8, 0.5),
			s.on_head(-0.1, 0.76, 0.43),
			s.on_head(-0.2, 0.98, 0.52)
		]
		for i: int in 3:
			s.cap(tines[i * 2], tines[i * 2 + 1], 0.036, 0.01, ANTLER, 0.02, VolumeSculpt.HORNY)
	if s.has("sting_tail"):
		_add_sting(s)
	if s.is_giant:
		for tree: Vector3 in [
			Vector3(1.28, 0.1, -0.7), Vector3(1.42, 0.13, -0.4), Vector3(-1.3, 0.12, -0.6)
		]:
			var x := tree.x
			var h := tree.y
			s.cap(Vector3(x, 0, 0.5), Vector3(x, h, 0.5), 0.015, 0.015, TREE_TRUNK, 0.004)
			s.cap(
				Vector3(x, h * 0.8, 0.5),
				Vector3(x, h * 2.6, 0.5),
				0.075,
				0.004,
				TREE_TOP,
				0.004,
				VolumeSculpt.HORNY
			)


## A hand at the wrist, pointing along direction in the side view.
static func add_hand(s: VolumeSculpt, wrist: Vector3, direction: Vector2, size: float) -> void:
	var finger := VolumeSculpt.mix(s.skin, s.dark, 0.2)
	s.ball(_on_hand(wrist, direction, size, 0.05, 0, 0), 0.085 * size, s.skin, 0.05)
	for z: float in [-0.06, 0.0, 0.06]:
		s.curve(
			[
				_on_hand(wrist, direction, size, 0.08, 0, z),
				_on_hand(wrist, direction, size, 0.2, 0.03, z * 1.4),
				_on_hand(wrist, direction, size, 0.29, -0.03, z * 1.5)
			],
			0.036 * size,
			0.024 * size,
			finger,
			0.015,
			VolumeSculpt.FLESH,
			3
		)
	s.curve(
		[
			_on_hand(wrist, direction, size, 0.03, 0.05, -0.03),
			_on_hand(wrist, direction, size, 0.1, 0.13, -0.05),
			_on_hand(wrist, direction, size, 0.19, 0.13, -0.04)
		],
		0.036 * size,
		0.024 * size,
		finger,
		0.02,
		VolumeSculpt.FLESH,
		3
	)


static func _on_hand(
	wrist: Vector3, d: Vector2, size: float, f: float, up: float, z: float
) -> Vector3:
	return wrist + Vector3(d.x * f - d.y * up, d.y * f + d.x * up, z) * size


## Three toes at the end of a leg that points at the angle around.
static func _add_toes(s: VolumeSculpt, foot: Vector3, around: float, size: float) -> void:
	var ahead := Vector3(cos(around), 0, sin(around))
	var side := Vector3(-ahead.z, 0, ahead.x)
	var down := -0.22 if s.is_bell else 0.0
	for l: float in [-0.07, 0.0, 0.07]:
		var at := foot + (ahead * 0.12 + side * l + Vector3(0, down * 0.3, 0)) * size
		s.ball(at, 0.05 * size, VolumeSculpt.mix(s.skin, s.dark, 0.35), 0.02)


static func _add_walker_legs(s: VolumeSculpt) -> void:
	for leg: Vector2 in WALKER_LEGS:
		add_walker_leg(s, leg)


## One leg of a walker on all fours, leg as in WALKER_LEGS.
static func add_walker_leg(s: VolumeSculpt, leg: Vector2) -> void:
	var toes := VolumeSculpt.mix(s.skin, s.dark, 0.35)
	var foot := Vector3(leg.y, 0.09, 0.27)
	var knee := Vector3(leg.y - 0.02, 0.34, 0.26)
	s.cap(Vector3(leg.x, s.y(0.62), 0.2), knee, 0.18, 0.125, s.skin, 0.09)
	s.cap(knee, foot, 0.125, 0.12, s.skin, 0.05)
	s.ellipsoid(Vector3(leg.y + 0.04, 0.07, 0.27), Vector3(0.17, 0.08, 0.13), s.skin, 0.05)
	for z: float in [-0.075, 0.0, 0.075]:
		s.ball(Vector3(foot.x + 0.17, 0.05, 0.27 + z), 0.05, toes, 0.02)


static func _add_walker_fins(s: VolumeSculpt) -> void:
	for i: int in WALKER_LEGS.size():
		add_walker_fin(s, i)


## The fin of a walker where its leg i of WALKER_LEGS would be; the hind one is smaller.
static func add_walker_fin(s: VolumeSculpt, i: int) -> void:
	var x := WALKER_LEGS[i].x
	var root := Vector3(x, s.y(0.62), 0.26)
	var size := 0.72 if i == 1 else 1.0
	var tips: Array[Vector3] = []
	for tip: Vector3 in [
		Vector3(x - 0.02, 0.26, 0.62),
		Vector3(x - 0.2, 0.12, 0.72),
		Vector3(x - 0.38, 0.1, 0.66),
		Vector3(x - 0.5, 0.18, 0.5)
	]:
		tips.append(
			Vector3(
				x + (tip.x - x) * size,
				0.62 + (tip.y - 0.62) * size + s.lift * 0.6,
				0.26 + (tip.z - 0.26) * size
			)
		)
	add_fan(s, root, tips, 0.075, 0.05, 0.014)


## Spokes from root to each tip with webbing between them.
static func add_fan(
	s: VolumeSculpt, root: Vector3, tips: Array[Vector3], spoke: float, blend: float, web: float
) -> void:
	for i: int in tips.size():
		s.cap(root, tips[i], spoke, 0.018, VolumeSculpt.ACCENT if i > 0 else s.skin, blend)
		if i > 0:
			s.triangle(root, tips[i - 1], tips[i], web)


static func _add_coil_legs(s: VolumeSculpt) -> void:
	for x: float in coil_legs(s):
		if s.has_fins:
			add_coil_fin(s, x)
			continue
		add_coil_leg(s, x)


## Where the little feet of a coil sit along the body, front first.
static func coil_legs(s: VolumeSculpt) -> Array:
	return RISEN_COIL_LEGS if s.rise > 0 else COIL_LEGS


static func add_coil_fin(s: VolumeSculpt, x: float) -> void:
	var tips: Array[Vector3] = [
		Vector3(x + 0.02, 0.2, 0.58), Vector3(x - 0.16, 0.1, 0.6), Vector3(x - 0.28, 0.14, 0.48)
	]
	add_fan(s, Vector3(x, 0.4, 0.24), tips, 0.06, 0.04, 0.014)


static func add_coil_leg(s: VolumeSculpt, x: float) -> void:
	s.cap(Vector3(x, 0.36, 0.22), Vector3(x + 0.03, 0.09, 0.36), 0.097, 0.073, s.skin, 0.06)
	_add_toes(s, Vector3(x + 0.05, 0.07, 0.37), 0.45, 0.62)


static func _add_round_legs(s: VolumeSculpt) -> void:
	var angles := round_legs(s)
	add_round_neck(s)
	var legs: Array[Array] = []
	for i: int in angles.size():
		var p := round_leg(s, i, angles[i])
		add_round_leg(s, p, angles[i])
		legs.append(p)
	# Fins web the legs down to the knees, half as far as Gliding Fins, which reach the feet.
	if s.has_fins or s.has("gliding_fins"):
		add_round_webs(s, legs, s.has("gliding_fins"))


## The angles around the trunk of a star's or a bell's legs, front first.
static func round_legs(s: VolumeSculpt) -> Array:
	return RISEN_STAR_LEGS if s.rise > 0 and not s.is_bell else ROUND_LEGS


## The neck a risen star or bell stands on, under the trunk.
static func add_round_neck(s: VolumeSculpt) -> void:
	var cy := s.centre_y
	if s.long_neck:
		s.cap(Vector3(0, cy - 0.2, 0), Vector3(0, cy - 0.75, 0), 0.2, 0.26, s.skin, 0.15)


## The four points of the curve of leg i of a star or a bell at angle t: hip, two bends, foot.
static func round_leg(s: VolumeSculpt, i: int, t: float) -> Array[Vector3]:
	var cy := s.centre_y
	var hip_y := cy - 0.75 if s.long_neck else cy - 0.16
	var out := Vector3(cos(t), 0, sin(t))
	if s.is_bell:
		return [
			out * 0.42 + Vector3(0, cy - 0.22, 0),
			out * 0.62 + Vector3(0, cy - 0.45, 0),
			out * 0.3 + Vector3(0, cy - 0.7, 0),
			out * 0.55 + Vector3(0, 0.3 + 0.06 * (i % 2), 0)
		]
	return [
		out * 0.25 + Vector3(0, hip_y, 0),
		out * 0.6 + Vector3(0, hip_y + 0.22, 0),
		out * 0.78 + Vector3(0, 0.3, 0),
		out * 1.02 + Vector3(0, 0.08, 0)
	]


static func add_round_leg(s: VolumeSculpt, p: Array[Vector3], t: float) -> void:
	s.curve(
		p,
		0.12 if s.is_bell else 0.2,
		0.06 if s.is_bell else 0.085,
		s.skin,
		0.1,
		VolumeSculpt.FLESH,
		7
	)
	_add_toes(s, p[3], t, 0.8 if s.is_bell else 0.95)


## The webbing between neighbouring legs, each leg as round_leg() gives it: to the knees, or
## to the feet.
static func add_round_webs(s: VolumeSculpt, legs: Array[Array], to_feet: bool) -> void:
	for i: int in range(1, legs.size()):
		var before: Array = legs[i - 1]
		var leg: Array = legs[i]
		var knee_before: Vector3 = (before[1] + before[2]) / 2.0
		var knee: Vector3 = (leg[1] + leg[2]) / 2.0
		s.triangle(before[0], knee_before, knee, 0.016, VolumeSculpt.ACCENT, 0.04)
		if to_feet:
			s.triangle(knee_before, knee, before[3], 0.016)
			s.triangle(knee, before[3], leg[3], 0.016)


static func add_eight_legs(s: VolumeSculpt) -> void:
	for i: int in SPIDER_LEGS.size():
		add_spider_leg(s, i)


## The spider leg pair i of SPIDER_LEGS.
static func add_spider_leg(s: VolumeSculpt, i: int) -> void:
	var hip_y := s.centre_y - 0.05 if s.is_round else s.y(0.72)
	var reach := 0.9 if s.is_round else 1.0
	var x := SPIDER_LEGS[i].x
	var f := SPIDER_LEGS[i].y
	var bend := 0.05 if i < 2 else -0.05
	var leg: Array[Vector3] = [
		Vector3(x, hip_y, 0.26),
		Vector3((x + f) / 2 + bend, hip_y + 0.52, 0.62 * reach),
		Vector3(f * 0.92, hip_y * 0.6, 0.86 * reach),
		Vector3(f, 0.02, 0.98 * reach)
	]
	s.curve(leg, 0.085, 0.022, s.skin, 0.05, VolumeSculpt.FLESH, 8)
	s.ball(VolumeSculpt.highest_on(leg), 0.075, VolumeSculpt.mix(s.skin, s.dark, 0.55), 0.05)


## Knuckle Walk leans on long arms; Upright Walk stands; Tool Hands holds a lit staff.
static func _add_ape_legs(s: VolumeSculpt) -> void:
	add_ape_back(s)
	add_ape_front(s)


## The hind legs of a walker that stands: bent behind it on its fists, straight under it
## upright.
static func add_ape_back(s: VolumeSculpt) -> void:
	var toes := VolumeSculpt.mix(s.skin, s.dark, 0.35)
	if s.rise == 1:
		s.cap(Vector3(-0.4, 0.66, 0.2), Vector3(-0.24, 0.36, 0.3), 0.2, 0.13, s.skin, 0.08)
		s.cap(Vector3(-0.24, 0.36, 0.3), Vector3(-0.42, 0.09, 0.28), 0.13, 0.09, s.skin, 0.05)
		s.ellipsoid(Vector3(-0.33, 0.06, 0.29), Vector3(0.18, 0.07, 0.12), s.skin, 0.05)
		return
	s.cap(Vector3(-0.03, 0.95, 0.17), Vector3(0.07, 0.52, 0.2), 0.19, 0.125, s.skin, 0.08)
	s.cap(Vector3(0.07, 0.52, 0.2), Vector3(-0.02, 0.1, 0.2), 0.125, 0.09, s.skin, 0.05)
	s.ellipsoid(Vector3(0.08, 0.06, 0.21), Vector3(0.2, 0.07, 0.11), s.skin, 0.05)
	for z: float in [-0.06, 0.0, 0.06]:
		s.ball(Vector3(0.25, 0.045, 0.21 + z), 0.045, toes, 0.02)


## The arms of a walker that stands: leaning on its fists, an open hand, or the lit staff.
static func add_ape_front(s: VolumeSculpt) -> void:
	if s.rise == 1:
		var toes := VolumeSculpt.mix(s.skin, s.dark, 0.35)
		s.cap(Vector3(0.3, 1.05, 0.3), Vector3(0.46, 0.58, 0.46), 0.15, 0.11, s.skin, 0.08)
		s.cap(Vector3(0.46, 0.58, 0.46), Vector3(0.62, 0.14, 0.42), 0.11, 0.085, s.skin, 0.05)
		s.ellipsoid(Vector3(0.66, 0.09, 0.42), Vector3(0.12, 0.09, 0.12), s.skin, 0.04)
		for z: float in [-0.07, 0.0, 0.07]:
			s.ball(Vector3(0.75, 0.06, 0.42 + z), 0.045, toes, 0.02)
		return
	if s.rise == 2:
		s.cap(Vector3(0.04, 1.52, 0.32), Vector3(-0.02, 1.12, 0.5), 0.115, 0.09, s.skin, 0.07)
		s.cap(Vector3(-0.02, 1.12, 0.5), Vector3(0.3, 0.9, 0.52), 0.09, 0.065, s.skin, 0.04)
		add_hand(s, Vector3(0.3, 0.9, 0.52), Vector2(0.85, -0.5), 0.95)
		return
	s.cap(Vector3(0.04, 1.5, 0.32), Vector3(0.2, 1.18, 0.46), 0.115, 0.09, s.skin, 0.07)
	s.cap(Vector3(0.2, 1.18, 0.46), Vector3(0.56, 1.32, 0.1), 0.09, 0.065, s.skin, 0.04)
	_add_fist_on_staff(s, Vector3(0.64, 1.34, 0.05))


## An arm from the shoulder, its elbow and wrist given from the shoulder.
static func _add_arm(s: VolumeSculpt, shoulder: Vector3, elbow: Vector3, wrist: Vector3) -> void:
	s.cap(shoulder, shoulder + elbow, 0.1, 0.075, s.skin, 0.07)
	s.cap(shoulder + elbow, shoulder + wrist, 0.075, 0.058, s.skin, 0.04)


## An arm held up, its open hand above the shoulder.
static func _add_raised_arm(s: VolumeSculpt, shoulder: Vector3) -> void:
	_add_arm(s, shoulder, Vector3(0.22, 0.2, 0.2), Vector3(0.3, 0.52, 0.22))
	add_hand(s, shoulder + Vector3(0.3, 0.52, 0.22), Vector2(0.3, 0.95), 0.9)


## A fist round the walker's lit staff, which stands on the ground in the middle.
static func _add_fist_on_staff(s: VolumeSculpt, fist: Vector3) -> void:
	s.ball(fist, 0.1, s.skin, 0.04)
	var finger := VolumeSculpt.mix(s.skin, s.dark, 0.2)
	for u: float in [-0.05, 0.02, 0.09]:
		var grip := fist + Vector3(0, u - 0.02, 0)
		s.curve(
			[
				grip + Vector3(-0.04, 0, 0.05),
				grip + Vector3(0.1, 0, 0.04),
				Vector3(grip.x + 0.12, grip.y, 0)
			],
			0.035,
			0.03,
			finger,
			0.012,
			VolumeSculpt.FLESH,
			3
		)
	var x := fist.x + 0.02
	var top := fist.y + STAFF_ABOVE_FIST
	s.cap(
		Vector3(x, 0.04, 0),
		Vector3(x, top, 0),
		0.04,
		0.034,
		VolumeSculpt.WOOD,
		0.004,
		VolumeSculpt.HORNY
	)
	s.ellipsoid(
		Vector3(x, top + 0.16, 0), Vector3(0.1, 0.19, 0.1), STAFF_LIGHT, 0.01, VolumeSculpt.GLOWING
	)
	for u: float in [-0.05, 0.05]:
		s.ellipsoid(
			Vector3(x, top - 0.03 + u, 0),
			Vector3(0.065, 0.022, 0.065),
			VolumeSculpt.HORN,
			0.004,
			VolumeSculpt.HORNY
		)


static func _add_sucker_arm(s: VolumeSculpt) -> void:
	var arm: Array[Vector3] = [
		Vector3(0.42, s.y(0.74), 0.24),
		Vector3(0.8, s.y(0.4), 0.52),
		Vector3(1.12, s.y(0.52), 0.6),
		Vector3(1.3, s.y(0.9), 0.56),
		Vector3(1.12, s.y(1.08), 0.52),
		Vector3(1.02, s.y(0.9), 0.5)
	]
	s.curve(arm, 0.12, 0.03, s.skin, 0.06, VolumeSculpt.FLESH, 9)
	for i: int in range(1, 3):
		for j: int in 4:
			var at := arm[i].lerp(arm[i + 1], j / 4.0)
			s.ball(
				at + Vector3(-0.02, 0.05, 0.075 - 0.012 * i),
				0.036 - 0.004 * i,
				SUCKER,
				0.008,
				VolumeSculpt.WET
			)


static func _add_quills(s: VolumeSculpt) -> void:
	for i: int in QUILLS:
		var u := (i % 7) / 6.0
		var row := floori(i / 7.0)
		var t := 0.05 + row * 0.36
		var x := 0.34 - u * 0.92 + (row % 2) * 0.07
		var up := cos(t)
		var out := sin(t)
		var length := 0.42 - absf(u - 0.5) * 0.16 - row * 0.05
		var h := 0.8 + up * 0.27
		var z := out * 0.27
		var middle := Vector3(
			x - 0.16 * length / 0.4, s.y(h + up * length * 0.6), z + out * length * 0.6
		)
		var tip := Vector3(x - 0.3 * length / 0.4, s.y(h + up * length), z + out * length)
		s.cap(
			Vector3(x, s.y(h), z), middle, 0.026, 0.022, VolumeSculpt.INK, 0.012, VolumeSculpt.HORNY
		)
		s.cap(middle, tip, 0.022, 0.004, VolumeSculpt.HORN, 0.002, VolumeSculpt.HORNY)


static func _add_sky_wings(s: VolumeSculpt) -> void:
	var shoulder := Vector3(0.12, s.y(1), 0.16)
	var elbow := Vector3(-0.1, s.y(1.62), 0.5)
	var wrist := Vector3(0.02, s.y(2.05), 0.8)
	var tips: Array[Vector3] = [
		Vector3(-0.62, s.y(2.12), 1.02),
		Vector3(-0.95, s.y(1.74), 0.92),
		Vector3(-0.98, s.y(1.36), 0.7),
		Vector3(-0.6, s.y(1.06), 0.3)
	]
	s.cap(shoulder, elbow, 0.1, 0.065, s.skin, 0.06)
	s.cap(elbow, wrist, 0.065, 0.045, s.skin, 0.04)
	var previous := wrist
	for i: int in tips.size():
		var root := wrist if i < 3 else elbow
		s.cap(root, tips[i], 0.034, 0.012, s.skin, 0.02)
		s.triangle(root, previous, tips[i], 0.013, VolumeSculpt.ACCENT, 0.02)
		if i == 2:
			s.triangle(wrist, elbow, tips[i], 0.013, VolumeSculpt.ACCENT, 0.02)
		previous = tips[i]
	s.triangle(shoulder, elbow, tips[3], 0.013, VolumeSculpt.ACCENT, 0.02)


static func _add_sting(s: VolumeSculpt) -> void:
	var shift := Vector2.ZERO
	if s.is_coil:
		shift = Vector2(-0.75, -0.45)
	elif s.is_round:
		shift = Vector2(0.3, s.centre_y - 0.8)
	elif s.stands and s.rise > 1:
		shift = Vector2(0.36, 0.2)
	var joints: Array[Vector3] = []
	for joint: Vector2 in [
		Vector2(-0.55, 0.8),
		Vector2(-0.98, 0.72),
		Vector2(-1.22, 1.1),
		Vector2(-1.12, 1.55),
		Vector2(-0.76, 1.74)
	]:
		var h := joint.y if s.is_round else s.y(joint.y) + shift.y
		joints.append(Vector3(joint.x + shift.x, h, 0))
	var shade := VolumeSculpt.mix(s.skin, s.dark, 0.3)
	for i: int in 4:
		for j: int in 2:
			var radius := 0.15 - i * 0.014
			s.ellipsoid(
				joints[i].lerp(joints[i + 1], j / 2.0),
				Vector3.ONE * radius,
				s.skin if j == 1 else shade,
				0.02
			)
	var end := joints[4]
	s.ball(end, 0.13, VolumeSculpt.ACCENT, 0.03)
	s.curve(
		[end, end + Vector3(0.2, 0.03, 0), end + Vector3(0.3, -0.2, 0)],
		0.08,
		0.008,
		VolumeSculpt.INK,
		0.03,
		VolumeSculpt.HORNY,
		5
	)
