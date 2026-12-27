## The answers to dangers on the Body and Metabolism trees, from build() of Beast in
## research/evolution-sketch.html. The Senses answers sit with the senses in volume_senses.gd;
## down, pale skin and quick warmth cover the whole skin through the shader's features.
##
##   VolumeAnswers.add_answers(sculpt, tail_end)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const SHELL := Color("8a6a45")
const SHELL_RIM := Color("d9b77e")
const PLATE := Color("d8b079")
const SIDE_PLATE := Color("c4955c")
const ANCHOR := Color("5e6470")
const WATER := Color("56b8ea")
const SHIELD_RIB := Color("d58b45")
const SHIELD := Color("ffe3a8")
const POISON := Color("b04be0")
const ACID := Color("b8f03a")
const FILTER := Color("fff1cf")
const SPIKES: Array[Vector3] = [
	Vector3(-0.5, 1.12, 0.1),
	Vector3(-0.22, 1.3, 0.13),
	Vector3(0.08, 1.32, 0.13),
	Vector3(0.34, 1.15, 0.1),
	Vector3(-0.38, 1.0, 0.38),
	Vector3(-0.06, 1.1, 0.42),
	Vector3(0.24, 1.02, 0.38)
]
const SALT: Array[Vector3] = [
	Vector3(0.3, 1.12, 0.1),
	Vector3(0.1, 1.17, 0.05),
	Vector3(-0.12, 1.16, 0.12),
	Vector3(-0.34, 1.1, 0.04),
	Vector3(-0.5, 1.0, 0.14),
	Vector3(0.18, 1.02, 0.27),
	Vector3(-0.06, 1.05, 0.28),
	Vector3(-0.28, 1.0, 0.27)
]
const SHIELD_RIBS := 9


## How high the back reaches, for the sail and the leaves that sit on it.
static func back_top(s: VolumeSculpt) -> float:
	return 1.32 if _shell(s) > 0 else 1.12


static func add_answers(s: VolumeSculpt, tail_end: Vector3) -> void:
	s.use("back")
	if s.stands and s.rise > 1 and s.answer("hunters", "body") > 0:
		s.use("")
		s.ellipsoid(
			Vector3(-0.27, 1.34, 0), Vector3(0.24, 0.47, 0.4), SHELL, 0.02, VolumeSculpt.SHELL
		)
		s.ellipsoid(
			Vector3(-0.13, 1.34, 0), Vector3(0.07, 0.5, 0.44), SHELL_RIM, 0.02, VolumeSculpt.HORNY
		)
		s.use("back")
	var shell := _shell(s)
	if shell > 0:
		_add_shell(s, shell)
	var storm := s.answer("storm", "body")
	if storm > 0:
		for i: int in 5:
			var x := 0.38 - i * 0.21
			s.ellipsoid(
				Vector3(x, s.y(1.1 - 0.02 * absf(i - 1)), 0),
				Vector3(0.17, 0.055, 0.2),
				PLATE,
				0.012,
				VolumeSculpt.HORNY,
				-0.22
			)
			s.ellipsoid(
				Vector3(x, s.y(0.92), 0.31),
				Vector3(0.15, 0.16, 0.06),
				SIDE_PLATE,
				0.012,
				VolumeSculpt.HORNY,
				-0.15
			)
	var water := s.answer("heat", "metabolism")
	if water == 1:
		s.ellipsoid(Vector3(-0.12, s.y(1.12), 0), Vector3(0.27, 0.27, 0.24), s.skin, 0.1)
		s.ellipsoid(
			Vector3(-0.12, s.y(1.14), 0.1), Vector3(0.2, 0.18, 0.17), WATER, 0.02, VolumeSculpt.WET
		)
	elif water > 1:
		for i: int in SALT.size():
			var c := SALT[i]
			s.cap(
				Vector3(c.x, s.y(c.y - 0.05), c.z),
				Vector3(c.x + (i % 3 - 1) * 0.05, s.y(c.y + 0.13), c.z * 1.4),
				0.06,
				0.012,
				VolumeSculpt.WHITE,
				0.008,
				VolumeSculpt.METAL
			)
	if s.answer("famine", "metabolism") > 1:
		# Endless Store keeps its food as a soft round belly, so it looks apart from Long Sleep.
		s.use("belly")
		s.ellipsoid(
			Vector3(-0.06, s.y(0.54), 0.2),
			Vector3(0.36, 0.22, 0.2),
			VolumeSculpt.mix(s.belly, s.skin, 0.3),
			0.12
		)
	s.use("")
	if storm > 1:
		_add_anchor(s, tail_end)
	if s.answer("heat", "body") > 1:
		_add_heat_shield(s)
	_add_mouth_answers(s)


static func _shell(s: VolumeSculpt) -> int:
	if s.stands and s.rise > 1:
		return 0
	return s.answer("hunters", "body")


static func _add_shell(s: VolumeSculpt, level: int) -> void:
	s.dome(Vector3(-0.08, s.y(0.86), 0), Vector3(0.62, 0.5, 0.5), s.y(0.84), SHELL, 0.015)
	s.ellipsoid(
		Vector3(-0.08, s.y(0.84), 0), Vector3(0.66, 0.07, 0.53), SHELL_RIM, 0.02, VolumeSculpt.HORNY
	)
	if s.is_coil and s.current_frame().is_empty():
		for part: Vector3 in [Vector3(-0.92, 0.42, 0.32), Vector3(-1.24, 0.4, 0.27)]:
			var r := part.z
			s.dome(
				Vector3(part.x, part.y + 0.04, 0),
				Vector3(r * 0.8, r * 1.02, r * 0.98),
				part.y + 0.05,
				SHELL,
				0.015
			)
			s.ellipsoid(
				Vector3(part.x, part.y + 0.04, 0),
				Vector3(r * 0.85, 0.045, r * 1.03),
				SHELL_RIM,
				0.02,
				VolumeSculpt.HORNY
			)
	if level < 2:
		return
	var middle := Vector3(-0.08, 0.8, 0)
	for spike: Vector3 in SPIKES:
		var out := (spike - middle).normalized() * 0.27
		s.cap(
			Vector3(spike.x, s.y(spike.y), spike.z),
			Vector3(spike.x + out.x, s.y(spike.y + out.y), spike.z + out.z),
			0.075,
			0.006,
			VolumeSculpt.HORN,
			0.02,
			VolumeSculpt.HORNY
		)


## An anchor that hangs from the tail and holds the creature down in a storm.
static func _add_anchor(s: VolumeSculpt, tail_end: Vector3) -> void:
	var shift := -0.42 if s.is_coil else 0.0
	s.set_frame(s.frame(Vector3.ZERO, Vector3(shift, 0, 0), 1.0))
	s.curve(
		[
			Vector3(tail_end.x - shift, tail_end.y, 0),
			Vector3(tail_end.x - shift - 0.3, tail_end.y + 0.05, 0),
			Vector3(-1.3, 0.34, 0)
		],
		0.035,
		0.03,
		ANCHOR,
		0.02,
		VolumeSculpt.METAL,
		5
	)
	s.cap(
		Vector3(-1.3, 0.34, 0),
		Vector3(-1.3, 0.04, 0),
		0.035,
		0.035,
		ANCHOR,
		0.02,
		VolumeSculpt.METAL
	)
	for x: float in [-1.52, -1.08]:
		s.curve(
			[
				Vector3(x, 0.2, 0),
				Vector3((x - 1.3) / 2.0 - 0.07 * signf(x + 1.3), -0.02, 0),
				Vector3(-1.3, 0.04, 0)
			],
			0.02,
			0.05,
			ANCHOR,
			0.02,
			VolumeSculpt.METAL,
			4
		)
	s.use("")


static func _add_heat_shield(s: VolumeSculpt) -> void:
	var root := s.on_head(-0.12, 0, 0.05)
	var previous := Vector3.ZERO
	for i: int in SHIELD_RIBS + 1:
		var t := -0.5 + i * (PI + 1) / SHIELD_RIBS - PI / 2
		var odd := i % 2
		var rib := s.on_head(
			-0.34 - 0.03 * odd,
			-0.02 + sin(t + 0.5) * (0.66 - 0.06 * odd),
			maxf(0, cos(t + 0.5)) * 0.62
		)
		s.cap(root, rib, 0.03, 0.02, SHIELD_RIB, 0.02)
		if i > 0:
			s.triangle(root, previous, rib, 0.016, SHIELD, 0.02)
		previous = rib


static func _add_mouth_answers(s: VolumeSculpt) -> void:
	var bite := s.answer("hunters", "metabolism")
	if bite > 0:
		for fang: Vector2 in [Vector2(0.4, 0.1), Vector2(0.27, 0.18)]:
			s.curve(
				[
					s.on_head(fang.x, -0.14, fang.y),
					s.on_head(fang.x + 0.05, -0.26, fang.y + 0.03),
					s.on_head(fang.x, -0.4, fang.y + 0.02)
				],
				0.045,
				0.006,
				VolumeSculpt.HORN,
				0.008,
				VolumeSculpt.HORNY,
				4
			)
			s.ball(
				s.on_head(fang.x, -0.45, fang.y + 0.02),
				0.028,
				ACID if bite > 1 else POISON,
				0.01,
				VolumeSculpt.GLOWING
			)
	if bite > 1:
		for drop: Vector3 in [
			Vector3(0.6, -0.16, 0.07),
			Vector3(0.74, -0.13, 0.055),
			Vector3(0.87, -0.17, 0.06),
			Vector3(0.97, -0.26, 0.045),
			Vector3(0.8, -0.27, 0.035)
		]:
			s.ball(s.on_head(drop.x, drop.y, 0.04), drop.z, ACID, 0.05, VolumeSculpt.GLOWING)
	var breath := s.answer("storm", "metabolism")
	if breath == 1:
		for i: int in 6:
			s.curve(
				[
					s.on_head(0.46 - i * 0.05, -0.1, 0.05 + i * 0.035),
					s.on_head(0.54 - i * 0.05, -0.24, 0.08 + i * 0.05),
					s.on_head(0.5 - i * 0.06, -0.42, 0.08 + i * 0.05)
				],
				0.022,
				0.008,
				FILTER,
				0.006,
				VolumeSculpt.HORNY,
				3
			)
	elif breath > 1:
		var throat := Vector3(0.52, s.y(0.92), 0)
		if s.is_round:
			throat = Vector3(0.24, s.centre_y - 0.24, 0)
		elif s.is_coil:
			throat = Vector3(0.6, s.y(1.02), 0)
		s.ellipsoid(
			throat, Vector3(0.33, 0.31, 0.37), VolumeSculpt.mix(s.skin, s.belly, 0.55), 0.08
		)
		s.ellipsoid(s.on_head(0.2, -0.12, 0.18), Vector3(0.17, 0.14, 0.14), s.skin, 0.05)
