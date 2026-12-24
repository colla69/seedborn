## The paths that only some planets grow, on the new creature: Regrower on the Body tree,
## Glow and Prism on the Senses tree, Rot and Ray eater on the Metabolism tree. A part is
## placed where it sits on a walker, and the frames of VolumeSculpt move it onto the other
## body plans. Glow is a sense with no eye, so it draws nothing wet; Prism sees, so
## VolumeSenses draws its eyes and this file adds what Prism grows on them.
##
##   VolumePlanetPaths.add_paths(sculpt, top)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeTrunk := preload("res://src/render/volume_trunk.gd")
const VolumeSenses := preload("res://src/render/volume_senses.gd")

const REGROW := Color("a8e6b4")
const SCAR := Color("7a4b55")
const GLOW_COOL := Color("8ff7e0")
const GLOW_WARM := Color("ffd36b")
const GLOW_PINK := Color("ff9ee6")
const SHADE := Color("2b2433")
const CRYSTAL := Color("dff6ff")
const MIRROR := Color("c9d3dc")
const RAINBOW: Array[Color] = [
	Color("ff6b8a"), Color("ffd24a"), Color("6be38f"), Color("5fb8ff"), Color("b58cff")
]
const ROT := Color("6b7340")
const MOULD := Color("b9d48a")
const SPORE := Color("c9b27a")
const ROOT := Color("e8dcc0")
const MUSHROOM := Color("b9473a")
const RAY_SCALE := Color("4e8a6a")
const DARK_COAT := Color("1d1b24")
const RAY_GLOW := Color("b8ff6a")
const EMBER := Color("ff7a1f")
const SUN := Color("ffe58a")

## Where the spots of Quick Skin sit: along the trunk, height, size.
const QUICK_SKIN: Array[Vector3] = [
	Vector3(0.3, 0.2, 0.1), Vector3(-0.05, -0.3, 0.12), Vector3(-0.4, 0.35, 0.09)
]
## Where the lights of Glow Spots sit on the side: along the trunk and height.
const GLOW_SPOTS: Array[Vector2] = [
	Vector2(0.7, 0.4),
	Vector2(0.3, 0.55),
	Vector2(-0.1, 0.45),
	Vector2(-0.5, 0.5),
	Vector2(0.5, -0.1),
	Vector2(0.05, -0.05),
	Vector2(-0.35, -0.1),
]
## The mushrooms of Fungus Garden on the back: along the trunk, stalk, cap.
const MUSHROOMS: Array[Vector3] = [
	Vector3(0.24, 0.2, 0.15), Vector3(-0.04, 0.3, 0.19), Vector3(-0.34, 0.18, 0.14)
]


static func add_paths(s: VolumeSculpt, top: float) -> void:
	_add_regrower(s, top)
	_add_glow(s)
	_add_prism(s, top)
	_add_rot(s, top)
	_add_ray_eater(s, top)
	s.use("")


## A point on the side of the trunk: along runs from the back (-1) to the front (1), and
## height from the belly (-1) to the back (1). Use it in the frame "back".
static func side(s: VolumeSculpt, along: float, height: float) -> Vector3:
	if s.is_round:
		return s.on_sphere(1.0 - along * 0.9, height * 0.75, 1.0)
	var across := 0.33 * sqrt(1.0 - height * height * 0.55)
	return Vector3(along * 0.55, s.y(0.82 + height * 0.27), across)


## Places a point given by side(): a round body has no frame for it.
static func _use_side(s: VolumeSculpt) -> void:
	s.use("" if s.is_round else "back")


static func _add_regrower(s: VolumeSculpt, top: float) -> void:
	var fresh := VolumeSculpt.mix(s.skin, REGROW, 0.65)
	_use_side(s)
	if s.has("quick_skin"):
		for spot: Vector3 in QUICK_SKIN:
			s.ellipsoid(
				side(s, spot.x, spot.y), Vector3(spot.z, spot.z * 0.7, spot.z * 0.6), fresh, 0.03
			)
	s.use("back")
	if s.has("spare_limbs"):
		var root := Vector3(-0.1, s.y(top - 0.06), 0)
		var tip := Vector3(0.22, s.y(top + 0.3), 0)
		s.curve([root, Vector3(-0.02, s.y(top + 0.26), 0), tip], 0.07, 0.045, fresh, 0.05)
		for toe: int in 3:
			var reach := Vector3(0.08, 0.03 - toe * 0.04, (toe - 1) * 0.04)
			s.cap(tip, tip + reach, 0.025, 0.015, s.dark, 0.01, VolumeSculpt.HORNY)
	if s.has("endless_body"):
		for i: int in 3:
			s.ellipsoid(
				Vector3(0.28 - i * 0.3, s.y(0.83), 0),
				Vector3(0.045, 0.4, 0.4),
				VolumeSculpt.mix(s.skin, REGROW, 0.9),
				0.01
			)
		for i: int in 4:
			s.ball(Vector3(0.32 - i * 0.24, s.y(top + 0.02), 0), 0.055, fresh, 0.03)
	s.use("tail")
	if s.has("lost_tail"):
		s.ellipsoid(Vector3(-0.66, s.y(0.86), 0), Vector3(0.03, 0.15, 0.15), SCAR, 0.01)
	s.use("")
	if s.has("lost_tail"):
		var end := VolumeTrunk.tail_end(s)
		s.cap(end + Vector3(0.24, -0.14, 0), end, 0.085, 0.06, fresh, 0.03)
		s.ball(end + Vector3(-0.05, 0.03, 0), 0.06, REGROW, 0.03)
	if s.has("twin_heads"):
		_add_second_head(s)


## A smaller head on its own neck, behind and above the first one.
static func _add_second_head(s: VolumeSculpt) -> void:
	var k := s.head_scale
	var second := s.on_head(-0.36, 0.42)
	s.cap(s.on_head(-0.16, 0.08), second, 0.12 * k, 0.1 * k, s.skin, 0.08)
	s.ball(second, 0.18 * k, s.skin, 0.06)
	s.ball(second + Vector3(0.13, 0.04, 0.09) * k, 0.03 * k, VolumeSculpt.INK, 0.005)
	s.cap(
		second + Vector3(0.12, -0.08, 0) * k,
		second + Vector3(0.18, -0.05, 0) * k,
		0.016 * k,
		0.012 * k,
		VolumeSculpt.INK,
		0.004,
		VolumeSculpt.HORNY
	)


static func _add_glow(s: VolumeSculpt) -> void:
	var lit := VolumeSculpt.GLOWING
	_use_side(s)
	if s.has("glow_spots"):
		for spot: Vector2 in GLOW_SPOTS:
			s.ball(side(s, spot.x, spot.y), 0.04, GLOW_COOL, 0.01, lit)
	if s.has("light_speech"):
		for row: int in 3:
			for i: int in 6:
				var at := side(s, 0.85 - i * 0.32, 0.75 - row * 0.5)
				s.ellipsoid(
					at,
					Vector3(0.06, 0.02, 0.02),
					[GLOW_COOL, GLOW_PINK, GLOW_WARM][row],
					0.008,
					lit
				)
	s.use("")
	var k := s.head_scale
	if s.has("lure_lamp"):
		var bulb := s.on_head(0.36, 0.5)
		s.curve(
			[s.on_head(0.0, 0.2), s.on_head(0.08, 0.55), bulb], 0.022 * k, 0.014 * k, s.dark, 0.02
		)
		s.ball(bulb, 0.065 * k, GLOW_WARM, 0.01, lit)
	if s.has("light_beam"):
		var lamp := s.on_head(0.28, 0.2)
		s.ball(lamp - Vector3(0.04, 0, 0) * k, 0.1 * k, s.dark, 0.02)
		s.ellipsoid(
			lamp + Vector3(0.04, 0, 0) * k, Vector3(0.04, 0.085, 0.085) * k, SUN, 0.005, lit
		)
	if s.has("flash_burst"):
		for i: int in 5:
			var turn := -0.9 + i * 0.45
			var at := s.on_head(-0.22 + cos(turn) * 0.02, sin(turn) * 0.24, 0.12)
			s.ellipsoid(at, Vector3(0.035, 0.14, 0.08) * k, GLOW_PINK, 0.01, lit, turn)


static func _add_prism(s: VolumeSculpt, top: float) -> void:
	var eyes := VolumeSenses.eye_places(s)
	var r := VolumeSenses.eye_radius(s)
	for eye: Array in eyes:
		var c: Vector3 = eye[0]
		var d: Vector3 = eye[1]
		if s.has("shaded_eyes"):
			var brow := c + d * r * 0.5 + Vector3(0, r * 0.95, 0)
			s.cap(brow - d * r * 0.6, brow + d * r * 0.9, r * 0.6, r * 0.45, SHADE, 0.01)
		if s.has("prism_eyes"):
			for i: int in 3:
				var at := c + d * r * 1.15 + Vector3(0, (i - 1) * r * 0.6, 0)
				s.ball(at, r * 0.26, RAINBOW[i * 2], 0.002, VolumeSculpt.GLOWING)
	var k := s.head_scale
	if s.has("bent_sight"):
		var base := s.on_head(-0.02, 0.24)
		s.triangle(
			base + Vector3(-0.08, 0, 0) * k,
			base + Vector3(0.08, 0, 0) * k,
			base + Vector3(0.02, 0.24, 0) * k,
			0.04 * k,
			CRYSTAL,
			0.01,
			VolumeSculpt.SHELL
		)
	_use_side(s)
	if s.has("mirror_eyes"):
		for i: int in 5:
			var at := side(s, 0.7 - i * 0.34, 0.3 - (i % 2) * 0.35)
			s.ellipsoid(at, Vector3(0.06, 0.06, 0.02), MIRROR, 0.005, VolumeSculpt.METAL)
	s.use("back")
	if s.has("light_weaver"):
		for i: int in 5:
			var x := 0.36 - i * 0.2
			var h := top - 0.04
			s.triangle(
				Vector3(x - 0.08, s.y(h), 0),
				Vector3(x + 0.08, s.y(h), 0),
				Vector3(x - 0.02, s.y(h + 0.28 - absf(i - 2) * 0.05), 0),
				0.035,
				RAINBOW[i],
				0.01,
				VolumeSculpt.GLOWING
			)
	s.use("")


## Only the highest Metabolism step shows in full, so each step draws all of its look.
static func _add_rot(s: VolumeSculpt, top: float) -> void:
	if s.has("rot_gut"):
		_use_side(s)
		var gut := side(s, -0.05, -0.35)
		s.ellipsoid(gut, Vector3(0.28, 0.17, 0.1), ROT, 0.06)
		for i: int in 4:
			var bubble := gut + Vector3(-0.15 + i * 0.1, (i % 2) * 0.06 - 0.02, 0.08)
			s.ball(bubble, 0.04, MOULD, 0.01)
	if s.has("mould_skin") or s.has("fungus_garden"):
		_use_side(s)
		for i: int in 8:
			var at := side(s, 0.75 - i * 0.2, 0.6 - (i % 3) * 0.45)
			s.ball(at, 0.05 + (i % 2) * 0.02, MOULD, 0.05)
	s.use("back")
	if s.has("spore_cloud"):
		for i: int in 3:
			var x := 0.2 - i * 0.26
			var head := Vector3(x, s.y(top + 0.16 + (i % 2) * 0.06), 0)
			s.cap(Vector3(x, s.y(top - 0.05), 0), head, 0.03, 0.025, ROT, 0.02)
			s.ball(head, 0.08, SPORE, 0.03)
			s.ball(head + Vector3(0.05, 0.16, 0), 0.025, SPORE, 0.01)
	if s.has("fungus_garden"):
		for cap: Vector3 in MUSHROOMS:
			var foot := Vector3(cap.x, s.y(top - 0.04), 0)
			var under := foot + Vector3(0, cap.y, 0)
			s.cap(foot, under, 0.05, 0.04, ROOT, 0.02)
			s.dome(under, Vector3(cap.z, cap.z * 0.8, cap.z), under.y, MUSHROOM, 0.01)
			s.ball(under + Vector3(0.02, cap.z * 0.6, cap.z * 0.5), 0.02, ROOT, 0.004)
	s.use("belly")
	if s.has("root_threads"):
		for i: int in 4:
			var x := 0.18 - i * 0.14
			s.curve(
				[
					Vector3(x, s.y(0.5), 0.16),
					Vector3(x + 0.05, s.y(0.3), 0.22),
					Vector3(x - 0.03, s.y(0.12), 0.26)
				],
				0.026,
				0.012,
				ROOT,
				0.01
			)
	s.use("")


static func _add_ray_eater(s: VolumeSculpt, top: float) -> void:
	var lit := VolumeSculpt.GLOWING
	if s.has("ray_skin"):
		_use_side(s)
		for i: int in 9:
			var at := side(s, 0.8 - (i % 5) * 0.38, 0.55 if i < 5 else -0.05)
			s.ellipsoid(at, Vector3(0.07, 0.05, 0.03), RAY_SCALE, 0.02, VolumeSculpt.SHELL)
			s.ball(at + Vector3(0, 0.01, 0.025), 0.015, RAY_GLOW, 0.004, lit)
	s.use("back")
	if s.has("dark_coat") or s.has("inner_sun"):
		s.ellipsoid(Vector3(-0.08, s.y(top - 0.12), 0), Vector3(0.62, 0.2, 0.34), DARK_COAT, 0.1)
	if s.has("ray_sacs"):
		for i: int in 3:
			var at := Vector3(0.22 - i * 0.28, s.y(top + 0.02), 0)
			s.ball(at, 0.1, VolumeSculpt.mix(RAY_GLOW, s.skin, 0.4), 0.04, VolumeSculpt.MEMBRANE)
			s.ball(at, 0.045, RAY_GLOW, 0.01, lit)
	_use_side(s)
	if s.has("burning_touch"):
		for i: int in 4:
			var at := side(s, 0.9 - i * 0.12, -0.45 + i * 0.22)
			s.ball(at, 0.075 - i * 0.01, EMBER, 0.01, lit)
	if s.has("inner_sun"):
		var core := side(s, 0.05, 0.0)
		s.ball(core, 0.15, SUN, 0.03, lit)
		for i: int in 8:
			var turn := i * TAU / 8.0
			var at := core + Vector3(cos(turn), sin(turn), 0) * 0.21
			s.ball(at, 0.035, EMBER, 0.01, lit)
	s.use("")
