## The limbs of the old trees, drawn at the sockets of the end that holds them once the look
## names its limbs apart: one limb at each socket that VolumeLimbEnds.sockets() gives, with
## the shapes, colours and marks the old drawers in volume_sea_paths.gd, volume_rock_paths.gd,
## volume_cold_heat.gd and volume_gravity_air_paths.gd give them over the whole body. A limb
## that needs a leg under its foot gets a bare leg of its own, never a Strong Leg. What is
## not a limb, such as a raft on the back, add_once() draws once.
##
##   VolumeOlderLimbs.add_thin_leg(sculpt, socket)
##   VolumeOlderLimbs.add_once(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeSeaPaths := preload("res://src/render/volume_sea_paths.gd")
const VolumeRockPaths := preload("res://src/render/volume_rock_paths.gd")
const VolumeColdHeat := preload("res://src/render/volume_cold_heat.gd")


## The parts of the old limbs that are not a limb, once for both ends.
static func add_once(s: VolumeSculpt) -> void:
	var ends: Array[String] = [s.front, s.back]
	if ends.has("belly_slide"):
		s.use("belly")
		VolumeColdHeat.add_keel(s)
	if ends.has("sea_strider"):
		VolumeSeaPaths.add_strider_hull(s)
	if ends.has("tunnel_builder"):
		VolumeSeaPaths.add_tunnel_tail(s)
	s.use("")


## Thin Legs: a long, bent leg that stands far out from the belly.
static func add_thin_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var spread := _spread(s, socket)
	var knee := hip + spread * 0.3 + Vector3(0, 0.38, 0)
	var tip := foot + spread * 0.4 + Vector3(0, 0.01, 0)
	s.cap(hip, knee, 0.04, 0.03, VolumeSeaPaths.STRIDER_LEG, 0.02, VolumeSculpt.HORNY)
	s.cap(knee, tip, 0.03, 0.014, VolumeSeaPaths.STRIDER_LEG, 0.01, VolumeSculpt.HORNY)


## Oil Feet: a dark, shining pad under the foot that floats it.
static func add_oil_foot(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	_add_bare_leg(s, socket)
	s.ellipsoid(
		foot + Vector3(0, -0.03, 0),
		Vector3(0.13, 0.025, 0.07),
		VolumeSeaPaths.OIL,
		0.01,
		VolumeSculpt.WET,
		0.0,
		_turn(socket)
	)


## Stilt Legs: a tall leg that rises high over the back before it reaches down.
static func add_stilt_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var spread := _spread(s, socket)
	var knee := hip + spread * 0.25 + Vector3(0, 0.72, 0)
	var end: Vector3 = socket["foot"] + spread * 0.45
	s.cap(hip, knee, 0.05, 0.035, VolumeSeaPaths.STRIDER_LEG, 0.02, VolumeSculpt.HORNY)
	s.cap(knee, end, 0.035, 0.015, VolumeSeaPaths.STRIDER_LEG, 0.01)
	s.ball(knee, 0.05, VolumeSculpt.ACCENT, 0.01, VolumeSculpt.HORNY)


## Skate Fins: a wide, flat fin along the flank, for gliding over the sea.
static func add_skate_fin(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var along := _along(s, socket)
	var front := hip + along * 0.4 + Vector3(0, 0.02, 0)
	var back := hip - along * 0.5
	var out := hip + _out(s, socket) * 0.54 - along * 0.1 + Vector3(0, -0.12, 0)
	s.triangle(front, back, out, 0.014, VolumeSeaPaths.SKATE, 0.03)
	s.cap(front, out, 0.03, 0.016, s.dark, 0.02)


## Sea Strider: a long oar reaching out, its blade on the water.
static func add_strider_oar(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var foot: Vector3 = socket["foot"]
	var blade := foot + _spread(s, socket) * 0.3 + Vector3(0, 0.11, 0)
	s.curve(
		[hip + Vector3(0, -0.02, 0), hip.lerp(blade, 0.5) + Vector3(0, 0.18, 0), blade],
		0.03,
		0.012,
		VolumeSeaPaths.STRIDER_LEG,
		0.01,
		VolumeSculpt.HORNY,
		5
	)


## Slag Fins: a black stone fin, glowing at the edge.
static func add_slag_fin(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var along := _along(s, socket)
	var base_a := hip + along * 0.14
	var base_b := hip - along * 0.14
	var tip := hip.lerp(socket["foot"], 0.6) + _spread(s, socket) * 0.3
	s.triangle(base_a, base_b, tip, 0.05, VolumeSeaPaths.SLAG, 0.03, VolumeSculpt.SHELL)
	s.cap(base_a, tip, 0.02, 0.012, VolumeSeaPaths.LAVA, 0.005, VolumeSculpt.GLOWING)


## Crust Feet: a thick boot of cooled stone around the foot.
static func add_crust_foot(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	_add_bare_leg(s, socket)
	s.ellipsoid(
		foot + ahead * 0.02 + Vector3(0, 0.04, 0),
		Vector3(0.16, 0.1, 0.14),
		VolumeSeaPaths.CRUST,
		0.03,
		VolumeSculpt.HORNY
	)
	var glow := foot + ahead * 0.1 + _out(s, socket) * 0.06 + Vector3(0, 0.03, 0)
	s.ball(glow, 0.03, VolumeSeaPaths.LAVA, 0.005, VolumeSculpt.GLOWING)


## Digging Claws: three long shovel claws on the foot.
static func add_digging_claws(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	_add_bare_leg(s, socket)
	var across := Vector3(-ahead.z, 0, ahead.x)
	for i: int in 3:
		var root := foot + Vector3(0, 0.06, 0) + across * ((i - 1) * 0.06)
		s.cap(
			root,
			root + ahead * 0.3 + Vector3(0, -0.05, 0),
			0.055,
			0.018,
			VolumeSeaPaths.CLAW,
			0.01,
			VolumeSculpt.HORNY
		)


## Tunnel Builder: a flat spade on the foot to pack the walls.
static func add_tunnel_spade(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	_add_bare_leg(s, socket)
	s.ellipsoid(
		foot + socket["ahead"] * 0.08 + Vector3(0, 0.03, 0),
		Vector3(0.2, 0.04, 0.17),
		VolumeSeaPaths.RING,
		0.04,
		VolumeSculpt.HORNY,
		0.0,
		_turn(socket)
	)


## Belly Slide: a pale runner from the hip that slides along the ground and bends up in front.
static func add_slide_runner(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	s.curve(
		[
			socket["hip"],
			foot + Vector3(0, 0.04, 0) - ahead * 0.24,
			foot + Vector3(0, 0.04, 0) + ahead * 0.22,
			foot + Vector3(0, 0.22, 0) + ahead * 0.3
		],
		0.05,
		0.04,
		VolumeColdHeat.KEEL_EDGE,
		0.03,
		VolumeSculpt.HORNY,
		6
	)


## Shard Feet: three crystal shards growing out of the foot.
static func add_shard_foot(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var out := _out(s, socket)
	_add_bare_leg(s, socket)
	for i: int in 3:
		var at := foot + Vector3(0, -0.05, 0) + ahead * (-0.1 + i * 0.1) + out * 0.08
		var tip := (
			at + ahead * (0.06 * (i - 1)) + Vector3(0, 0.22 - absf(i - 1) * 0.06, 0) + out * 0.08
		)
		s.cap(
			at,
			tip,
			0.06,
			0.006,
			VolumeRockPaths.CRYSTAL_DEEP if i == 1 else VolumeRockPaths.CRYSTAL,
			0.01,
			VolumeSculpt.HORNY
		)


## Clinging Roots: a leg whose foot holds on with two bark roots, one to each side.
static func add_clinging_roots(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var out := _out(s, socket)
	_add_bare_leg(s, socket)
	for side: float in [-1.0, 1.0]:
		var points: Array[Vector3] = [
			foot + Vector3(0, 0.11, 0),
			foot + ahead * (side * 0.1) + out * 0.08 + Vector3(0, -0.05, 0),
			foot + ahead * (side * 0.28) + out * 0.16 + Vector3(0, -0.07, 0)
		]
		s.curve(points, 0.055, 0.012, VolumeRockPaths.BARK, 0.02, VolumeSculpt.HORNY, 3)


## Branch Arms: a bark arm that reaches out and up, and forks into two twigs.
static func add_branch_arm(s: VolumeSculpt, socket: Dictionary) -> void:
	var hip: Vector3 = socket["hip"]
	var ahead: Vector3 = socket["ahead"]
	var fork := hip + _spread(s, socket) * 0.5 + Vector3(0, 0.36, 0)
	var bark := VolumeRockPaths.BARK
	s.cap(hip, fork, 0.05, 0.03, bark, 0.04, VolumeSculpt.HORNY)
	s.cap(
		fork, fork + ahead * 0.16 + Vector3(0, 0.16, 0), 0.03, 0.01, bark, 0.02, VolumeSculpt.HORNY
	)
	s.cap(
		fork, fork - ahead * 0.12 + Vector3(0, 0.2, 0), 0.03, 0.01, bark, 0.02, VolumeSculpt.HORNY
	)


## Low Legs: a short, dark pillar on a broad foot.
static func add_low_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var pillar := VolumeSculpt.mix(s.skin, s.dark, 0.35)
	s.cap(socket["hip"], foot + Vector3(0, 0.02, 0), 0.15, 0.17, pillar, 0.08)
	s.ellipsoid(
		foot + socket["ahead"] * 0.02 + Vector3(0, -0.01, 0), Vector3(0.2, 0.06, 0.17), s.dark, 0.05
	)


## Ice Hooks: two metal hooks under the foot that grip the ice.
static func add_ice_hooks(s: VolumeSculpt, socket: Dictionary) -> void:
	var foot: Vector3 = socket["foot"]
	var ahead: Vector3 = socket["ahead"]
	var out := _out(s, socket)
	var across := Vector3(-ahead.z, 0, ahead.x)
	_add_bare_leg(s, socket)
	for side: float in [-1.0, 1.0]:
		var at := foot + across * (side * 0.05)
		s.curve(
			[
				at + Vector3(0, 0.12, 0),
				at + ahead * 0.06 + out * 0.05 + Vector3(0, -0.06, 0),
				at + ahead * 0.16 + out * 0.04 + Vector3(0, -0.02, 0)
			],
			0.04,
			0.008,
			VolumeColdHeat.HOOK,
			0.01,
			VolumeSculpt.METAL,
			4
		)


## Snow Paddles: a broad pale paddle under the foot, tilted to the side.
static func add_snow_paddle(s: VolumeSculpt, socket: Dictionary) -> void:
	_add_bare_leg(s, socket)
	s.ellipsoid(
		socket["foot"] + Vector3(0, 0.03, 0),
		Vector3(0.24, 0.05, 0.16),
		VolumeColdHeat.PADDLE,
		0.04,
		VolumeSculpt.HORNY,
		-0.25,
		_turn(socket) + 0.3
	)


## A plain leg of skin from the hip to the foot, for a limb whose mark sits on its foot.
static func _add_bare_leg(s: VolumeSculpt, socket: Dictionary) -> void:
	s.cap(socket["hip"], socket["foot"] + Vector3(0, 0.05, 0), 0.12, 0.08, s.skin, 0.06)


## The way out from the body at the socket: to the side of a long body, away from the trunk
## of a round one.
static func _out(s: VolumeSculpt, socket: Dictionary) -> Vector3:
	return socket["ahead"] if s.is_round else Vector3(0, 0, 1)


## The way along the body at the socket, away from its middle: forward for the front limb of
## a long body, back for its back limbs, around the trunk of a round one.
static func _along(s: VolumeSculpt, socket: Dictionary) -> Vector3:
	var ahead: Vector3 = socket["ahead"]
	if s.is_round:
		return Vector3(-ahead.z, 0, ahead.x)
	var index: int = socket["index"]
	return Vector3(1 if index <= 0 else -1, 0, 0)


## The way a limb that stands far out reaches from its socket.
static func _spread(s: VolumeSculpt, socket: Dictionary) -> Vector3:
	if s.is_round:
		return socket["ahead"]
	return (_along(s, socket) * 0.85 + _out(s, socket) * 0.5).normalized()


## The turn about the upright that lays a flat part along the way the foot points.
static func _turn(socket: Dictionary) -> float:
	var ahead: Vector3 = socket["ahead"]
	return atan2(ahead.z, ahead.x)
