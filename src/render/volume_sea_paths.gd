## The new creature's sea paths: Skimmer, Lava Swimmer and Digger on the Body tree,
## Current on the Senses tree, Sieve and Bitter Blood on the Metabolism tree. Each step
## adds a part of its own, so the fifth step shows the end of its path. Current gives
## no eyes, and what shows fire or a burning glow uses the GLOWING stuff.
##
##   VolumeSeaPaths.add_sea_paths(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")

const STRIDER_LEG := Color("3b3346")
const OIL := Color("2a2436")
const SKATE := Color("8fd0c8")
const HULL := Color("d8cdb6")
const SLAG := Color("2f2628")
const LAVA := Color("ff6a1f")
const FLAME := Color("ffc23a")
const CRUST := Color("575052")
const GLASS := Color("3c2a4f")
const CLAW := Color("efe2c4")
const EARTH := Color("8a6446")
const RING := Color("b98f6c")
const FLOW := Color("a8ecff")
const RIPPLES: Array[Color] = [Color("e9fbff"), Color("6cc6e8"), Color("2f7fb5")]
const TIDE_SHELL := Color("f1e3c8")
const TIDE_MARK := Color("4a6f9a")
const EAR_FLAP := Color("f2b6a4")
const FROND := Color("c9f0e6")
const BRISTLE := Color("f4ecd6")
const GILL := Color("e4566d")
const POUCH := Color("f5a3a8")
const NET := Color("e8dcc0")
const VEIN := Color("7bbf3a")
const SALT := Color("fbfbf4")
const MIST := Color("d9f08a")
const MILK := Color("e6f27a")
const SWEAT := Color("c8ff4a")


static func add_sea_paths(s: VolumeSculpt) -> void:
	_add_skimmer(s)
	_add_lava_swimmer(s)
	_add_digger(s)
	_add_current(s)
	_add_sieve(s)
	_add_bitter_blood(s)
	s.use("")


## Where the creature's feet stand, on every plan.
static func feet(s: VolumeSculpt) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if s.is_round:
		var angles: Array = (
			VolumeLimbs.RISEN_STAR_LEGS if s.rise > 0 and not s.is_bell else VolumeLimbs.ROUND_LEGS
		)
		for t: float in angles:
			var around := Vector3(cos(t), 0, sin(t))
			if s.is_bell:
				out.append(around * 0.55 + Vector3(0, 0.3, 0))
			else:
				out.append(around * 1.02 + Vector3(0, 0.08, 0))
	elif s.is_coil:
		for x: float in VolumeLimbs.COIL_LEGS.slice(0, 2):
			out.append(Vector3(x + 0.03, 0.09, 0.36))
	elif s.stands:
		out = [Vector3(0.12, 0.08, 0.24), Vector3(-0.16, 0.08, 0.24)]
	else:
		for leg: Vector2 in VolumeLimbs.WALKER_LEGS:
			out.append(Vector3(leg.y, 0.09, 0.27))
	return out


static func _add_skimmer(s: VolumeSculpt) -> void:
	s.use("belly")
	# Thin Legs: two pairs of long, bent legs stand far out from the belly.
	var tips: Array[Vector3] = []
	if s.has_whole_limb("thin_legs"):
		for ahead: float in [1.0, -1.0]:
			var hip := Vector3(0.1 * ahead - 0.06, s.y(0.6), 0.3)
			var knee := Vector3(0.36 * ahead - 0.06, s.y(0.98), 0.46)
			var tip := Vector3(0.78 * ahead - 0.06, s.y(0.1), 0.56)
			s.cap(hip, knee, 0.04, 0.03, STRIDER_LEG, 0.02, VolumeSculpt.HORNY)
			s.cap(knee, tip, 0.03, 0.014, STRIDER_LEG, 0.01, VolumeSculpt.HORNY)
			tips.append(tip)
	# Oil Feet: a dark, shining pad under every foot that floats it.
	if s.has_whole_limb("oil_feet"):
		var pads := tips.duplicate()
		if pads.is_empty():
			pads = [Vector3(0.38, s.y(0.12), 0.86), Vector3(-0.1, s.y(0.12), 0.86)]
		for at: Vector3 in pads:
			s.ellipsoid(at, Vector3(0.13, 0.025, 0.07), OIL, 0.01, VolumeSculpt.WET)
	# Stilt Legs: one tall pair rises high over the back before it reaches down.
	if s.has_whole_limb("stilt_legs"):
		var hip := Vector3(-0.44, s.y(0.66), 0.28)
		var knee := Vector3(-0.56, s.y(1.38), 0.5)
		s.cap(hip, knee, 0.05, 0.035, STRIDER_LEG, 0.02, VolumeSculpt.HORNY)
		s.cap(knee, Vector3(-0.9, s.y(0.1), 0.72), 0.035, 0.015, STRIDER_LEG, 0.01)
		s.ball(knee, 0.05, VolumeSculpt.ACCENT, 0.01, VolumeSculpt.HORNY)
	# Skate Fins: a wide, flat fin along each flank, for gliding over the sea.
	if s.has_whole_limb("skate_fins"):
		var front := Vector3(0.38, s.y(0.64), 0.3)
		var back := Vector3(-0.5, s.y(0.62), 0.3)
		var out := Vector3(-0.1, s.y(0.5), 0.84)
		s.triangle(front, back, out, 0.014, SKATE, 0.03)
		s.cap(front, out, 0.03, 0.016, s.dark, 0.02)
	# Sea Strider: a pale raft of shell over the back and two long oars reaching ahead.
	if s.has_whole_limb("sea_strider"):
		add_strider_hull(s)
		s.use("belly")
		s.curve(
			[
				Vector3(0.3, s.y(0.6), 0.34),
				Vector3(0.7, s.y(0.7), 0.64),
				Vector3(1.0, s.y(0.2), 0.74)
			],
			0.03,
			0.012,
			STRIDER_LEG,
			0.01,
			VolumeSculpt.HORNY,
			5
		)


## Sea Strider's pale raft of shell over the back.
static func add_strider_hull(s: VolumeSculpt) -> void:
	s.use("back")
	s.ellipsoid(
		Vector3(-0.08, s.y(1.08), 0), Vector3(0.56, 0.06, 0.42), HULL, 0.06, VolumeSculpt.SHELL
	)


static func _add_lava_swimmer(s: VolumeSculpt) -> void:
	s.use("tail")
	# Slag Fins: black stone fins on the hind back, glowing at the edge.
	if s.has_whole_limb("slag_fins"):
		for i: int in 2:
			var x := -0.5 - i * 0.26
			var base_a := Vector3(x + 0.14, s.y(0.94), 0)
			var base_b := Vector3(x - 0.14, s.y(0.9), 0)
			var tip := Vector3(x - 0.2, s.y(1.3 - i * 0.08), 0)
			s.triangle(base_a, base_b, tip, 0.05, SLAG, 0.03, VolumeSculpt.SHELL)
			s.cap(base_a, tip, 0.02, 0.012, LAVA, 0.005, VolumeSculpt.GLOWING)
	# Crust Feet: a thick boot of cooled stone around every foot.
	s.use("")
	if s.has_whole_limb("crust_feet"):
		for foot: Vector3 in feet(s):
			s.ellipsoid(
				foot + Vector3(0.02, 0.06, 0),
				Vector3(0.16, 0.1, 0.14),
				CRUST,
				0.03,
				VolumeSculpt.HORNY
			)
			s.ball(foot + Vector3(0.1, 0.03, 0.06), 0.03, LAVA, 0.005, VolumeSculpt.GLOWING)
	# Fire Mane: tongues of flame stand up along the neck and the front of the back.
	s.use("back")
	if s.has("fire_mane"):
		for i: int in 6:
			var x := 0.42 - i * 0.12
			var tall := 0.3 - absf(i - 1.5) * 0.04
			s.ellipsoid(
				Vector3(x, s.y(0.98 + tall * 0.6), 0),
				Vector3(0.075, tall, 0.07),
				FLAME if i % 2 == 0 else LAVA,
				0.02,
				VolumeSculpt.GLOWING,
				0.4
			)
	# Glass Hide: dark glass plates over the back and the flanks.
	if s.has("glass_hide"):
		for i: int in 4:
			var x := 0.22 - i * 0.2
			s.ellipsoid(
				Vector3(x, s.y(0.86 - (i % 2) * 0.12), 0.36),
				Vector3(0.13, 0.1, 0.06),
				GLASS,
				0.01,
				VolumeSculpt.SHELL,
				0.3
			)
	# Lava Whale: a heavy crusted hump that splits on a glowing seam and blows fire.
	if s.has("lava_whale"):
		s.ellipsoid(
			Vector3(-0.1, s.y(0.98), 0), Vector3(0.5, 0.24, 0.34), CRUST, 0.1, VolumeSculpt.HORNY
		)
		s.ellipsoid(
			Vector3(-0.1, s.y(1.21), 0), Vector3(0.4, 0.04, 0.11), LAVA, 0.02, VolumeSculpt.GLOWING
		)
		s.cap(
			Vector3(0.06, s.y(1.2), 0),
			Vector3(0.14, s.y(1.5), 0),
			0.05,
			0.12,
			FLAME,
			0.03,
			VolumeSculpt.GLOWING
		)
		s.use("tail")
		var root := Vector3(-0.95, s.y(1.0), 0)
		s.triangle(
			root,
			Vector3(-1.2, s.y(1.25), 0.3),
			Vector3(-1.2, s.y(1.25), -0.3),
			0.04,
			CRUST,
			0.03,
			VolumeSculpt.HORNY
		)


static func _add_digger(s: VolumeSculpt) -> void:
	s.use("")
	# Digging Claws: three long shovel claws on each front foot.
	if s.has_whole_limb("digging_claws"):
		var front := feet(s)[0]
		var ahead := (
			Vector3(1, 0, 0) if not s.is_round else Vector3(front.x, 0, front.z).normalized()
		)
		for i: int in 3:
			var side := Vector3(0, 0, (i - 1) * 0.06)
			var root := front + Vector3(0, 0.06, 0) + side
			s.cap(
				root,
				root + ahead * 0.3 + Vector3(0, -0.05, 0),
				0.055,
				0.018,
				CLAW,
				0.01,
				VolumeSculpt.HORNY
			)
	# Drill Nose: a hard cone with ridges grows far out of the nose.
	if s.has("drill_nose"):
		var base := s.on_head(0.34, -0.02)
		var tip := s.on_head(0.6, -0.05)
		s.cap(base, tip, 0.1, 0.012, CLAW, 0.02, VolumeSculpt.HORNY)
		for i: int in 3:
			var at := base.lerp(tip, 0.15 + i * 0.25)
			s.ellipsoid(
				at,
				Vector3(0.015, 0.09 - i * 0.025, 0.09 - i * 0.025),
				EARTH,
				0.005,
				VolumeSculpt.HORNY
			)
	# Ring Body: hard rings round the trunk, like a body made of hoops.
	s.use("back")
	if s.has("ring_body"):
		for i: int in 4:
			var x := 0.22 - i * 0.2
			s.ellipsoid(
				Vector3(x, s.y(0.78), 0),
				Vector3(0.05, 0.42, 0.44),
				VolumeSculpt.mix(RING, s.dark, 0.4),
				0.01,
				VolumeSculpt.HORNY
			)
	# Tunnel Builder: a flat spade tail to pack the walls, with clods of earth on the back.
	if s.has_whole_limb("tunnel_builder"):
		add_tunnel_tail(s)
	# Great Burrower: a wide shield over the head that pushes the earth aside.
	s.use("")
	if s.has("great_burrower"):
		s.ellipsoid(
			s.on_head(0.12, 0.12), Vector3(0.1, 0.3, 0.36), CLAW, 0.05, VolumeSculpt.SHELL, 0.5
		)
		s.cap(
			s.on_head(0.04, 0.2, 0.22),
			s.on_head(-0.1, 0.36, 0.28),
			0.05,
			0.02,
			RING,
			0.01,
			VolumeSculpt.HORNY
		)


## Tunnel Builder's flat spade tail, and the clods of earth on the back.
static func add_tunnel_tail(s: VolumeSculpt) -> void:
	s.use("tail")
	s.ellipsoid(
		Vector3(-0.92, s.y(0.9), 0), Vector3(0.28, 0.045, 0.26), RING, 0.05, VolumeSculpt.HORNY, 0.3
	)
	for i: int in 3:
		s.ball(
			Vector3(-0.26 - i * 0.14, s.y(1.16 - absf(i - 1) * 0.05), 0.08 * (i - 1)),
			0.09,
			EARTH,
			0.03
		)


static func _add_current(s: VolumeSculpt) -> void:
	s.use("belly")
	# Flow Line: a bold pale line along each flank that feels the water move.
	if s.has("flow_line"):
		var line: Array[Vector3] = []
		for i: int in 5:
			line.append(
				Vector3(0.38 - i * 0.24, s.y(0.74 + sin(i * 1.4) * 0.03), 0.38 - absf(i - 2) * 0.03)
			)
		s.curve(line, 0.035, 0.025, FLOW, 0.01, VolumeSculpt.FLESH, 6)
		for i: int in 5:
			s.ball(line[i], 0.045, s.dark, 0.005)
	# Ripple Sense: three raised arcs like ripples on the side, opening to the front.
	if s.has("ripple_sense"):
		for i: int in RIPPLES.size():
			var r := 0.08 + i * 0.07
			var at := Vector3(0.36 - i * 0.03, s.y(0.82), 0.38)
			s.curve(
				[
					at + Vector3(-r * 0.4, r, 0),
					at + Vector3(-r, 0, 0.02),
					at + Vector3(-r * 0.4, -r, 0)
				],
				0.025,
				0.02,
				RIPPLES[i],
				0.005,
				VolumeSculpt.FLESH,
				5
			)
	s.use("back")
	# Tide Clock: a round shell on the back, marked in a ring.
	if s.has("tide_clock"):
		var at := Vector3(-0.2, s.y(1.08), 0)
		s.ellipsoid(at, Vector3(0.22, 0.12, 0.22), TIDE_SHELL, 0.04, VolumeSculpt.SHELL)
		for i: int in 6:
			var t := i * TAU / 6.0
			s.ball(at + Vector3(cos(t) * 0.17, 0.08, sin(t) * 0.17), 0.03, TIDE_MARK, 0.004)
		s.cap(
			at + Vector3(0, 0.12, 0), at + Vector3(0.12, 0.13, 0.04), 0.022, 0.014, TIDE_MARK, 0.004
		)
	s.use("")
	# Deep Ear: two broad flaps hang from the sides of the head.
	if s.has("deep_ear"):
		s.ellipsoid(
			s.on_head(-0.12, -0.08, 0.26),
			Vector3(0.14, 0.2, 0.03),
			EAR_FLAP,
			0.02,
			VolumeSculpt.MEMBRANE,
			-0.4,
			0.5
		)
		s.ball(s.on_head(-0.04, 0.04, 0.24), 0.05, s.dark, 0.01)
	# Sea Reader: long feelers trail back from the head, with fronds on top.
	if s.has("sea_reader"):
		var root := s.on_head(0.0, 0.18, 0.12)
		s.curve(
			[
				root,
				s.on_head(-0.3, 0.42, 0.3),
				s.on_head(-0.8, 0.3, 0.4),
				s.on_head(-1.2, 0.1, 0.36)
			],
			0.03,
			0.012,
			FROND,
			0.01,
			VolumeSculpt.FLESH,
			7
		)
		for i: int in 3:
			s.cap(
				s.on_head(-0.06 * i, 0.2),
				s.on_head(-0.06 * i - 0.08, 0.4 - i * 0.04),
				0.03,
				0.01,
				FROND,
				0.01
			)


static func _add_sieve(s: VolumeSculpt) -> void:
	s.use("")
	# Sieve Mouth: a fringe of stiff bristles hangs from the jaw.
	if s.has("sieve_mouth"):
		for i: int in 7:
			var z := (i - 3) * 0.045
			s.cap(
				s.on_head(0.3, -0.08, z),
				s.on_head(0.32, -0.36, z),
				0.03,
				0.014,
				BRISTLE,
				0.004,
				VolumeSculpt.HORNY
			)
	# Comb Gills: red combs in a row down the side of the neck.
	if s.has("comb_gills"):
		for i: int in 4:
			s.ellipsoid(
				s.on_head(-0.18 - i * 0.08, -0.16 - i * 0.03, 0.26),
				Vector3(0.028, 0.14, 0.04),
				GILL,
				0.005,
				VolumeSculpt.MEMBRANE,
				-0.2
			)
	# Throat Pouch: a big soft pouch swells under the jaw.
	if s.has("throat_pouch"):
		s.ellipsoid(
			s.on_head(0.08, -0.3), Vector3(0.26, 0.2, 0.22), POUCH, 0.06, VolumeSculpt.MEMBRANE
		)
	# Food Net: a web spread wide in front of the mouth.
	if s.has("food_net"):
		var a := s.on_head(0.22, 0.02, 0.06)
		var b := s.on_head(0.42, 0.24, 0.3)
		var c := s.on_head(0.42, -0.3, 0.3)
		s.triangle(a, b, c, 0.01, NET, 0.02)
		s.cap(a, b, 0.018, 0.012, BRISTLE, 0.01, VolumeSculpt.HORNY)
		s.cap(a, c, 0.018, 0.012, BRISTLE, 0.01, VolumeSculpt.HORNY)
		s.cap(b, c, 0.012, 0.012, BRISTLE, 0.01, VolumeSculpt.HORNY)
	# Swarm Gulp: the jaw opens to a wide curtain of bristles over a full, heavy belly.
	if s.has("swarm_gulp"):
		s.ellipsoid(
			s.on_head(-0.12, -0.42), Vector3(0.4, 0.3, 0.3), POUCH, 0.1, VolumeSculpt.MEMBRANE
		)
		for i: int in 9:
			var z := (i - 4) * 0.05
			s.cap(
				s.on_head(0.3, 0.02, z),
				s.on_head(0.4, -0.5, z * 1.3),
				0.03,
				0.014,
				BRISTLE,
				0.004,
				VolumeSculpt.HORNY
			)


static func _add_bitter_blood(s: VolumeSculpt) -> void:
	s.use("belly")
	# Bitter Blood: green veins branch over the flank.
	if s.has("bitter_blood"):
		for i: int in 4:
			var x := 0.3 - i * 0.24
			s.curve(
				[
					Vector3(x, s.y(0.48), 0.38),
					Vector3(x - 0.08, s.y(0.66), 0.42),
					Vector3(x + 0.04, s.y(0.88), 0.36)
				],
				0.034,
				0.016,
				VEIN,
				0.005,
				VolumeSculpt.FLESH,
				4
			)
	# Bitter Milk: round sacs of yellow milk hang under the belly.
	if s.has("bitter_milk"):
		for i: int in 3:
			s.ball(
				Vector3(0.18 - i * 0.22, s.y(0.38), 0.26), 0.11, MILK, 0.02, VolumeSculpt.MEMBRANE
			)
	s.use("back")
	# Salt Beads: white crystal beads in rows on the back.
	if s.has("salt_beads"):
		for i: int in 7:
			var x := 0.32 - i * 0.13
			s.ellipsoid(
				Vector3(x, s.y(1.1 + (i % 2) * 0.03), 0.1 * (i % 3 - 1)),
				Vector3(0.06, 0.1, 0.06),
				SALT,
				0.005,
				VolumeSculpt.SHELL,
				0.7
			)
	# Sting Mist: short spouts on the back, each blowing a pale cloud.
	if s.has("sting_mist"):
		for i: int in 3:
			var x := 0.1 - i * 0.22
			var root := Vector3(x, s.y(1.0), 0)
			var mouth := Vector3(x - 0.04, s.y(1.16), 0)
			s.cap(root, mouth, 0.04, 0.03, s.dark, 0.02, VolumeSculpt.HORNY)
			s.ellipsoid(
				mouth + Vector3(-0.06, 0.12, 0),
				Vector3(0.16, 0.1, 0.13),
				MIST,
				0.06,
				VolumeSculpt.MEMBRANE
			)
	# Burning Sweat: glowing drops stand out all over the back and the flanks.
	if s.has("burning_sweat"):
		for i: int in 12:
			var x := 0.36 - i * 0.08
			s.ellipsoid(
				Vector3(x, s.y(1.02 - (i % 3) * 0.14), 0.18 + (i % 3) * 0.1),
				Vector3(0.05, 0.075, 0.05),
				SWEAT,
				0.01,
				VolumeSculpt.GLOWING
			)
