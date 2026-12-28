## The new creature's Metabolism traits, from build() of Beast in
## research/evolution-sketch.html. The highest Metabolism trait shows in full; each one
## under it shows as a faint glow on the chest.
##
##   VolumeMetabolism.add_metabolism(sculpt, top)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const SAIL_RIB := Color("d98c2b")
const SAIL := Color("ffc93f")
const LEAF_LIGHT := Color("78bf55")
const LEAF_DARK := Color("4f9a4a")
const STONES: Array[Color] = [Color("9b958f"), Color("c2b9ab"), Color("857f7b"), Color("aaa297")]
const EMBER_SHELL := Color("3a1a1c")
const EMBER := Color("ff7a1f")
const NIGHT_BELLY := Color("1b1846")
const STAR_DOT := Color("fff3a3")
const MAW := Color("7d1f33")
const HINT := Color("fff0a0")

## What the belly shows by the strongest trait there, and the number F8 hands the shader.
const BELLY_LOOK := {"stone_gut": 0, "slow_burn": 3, "star_blood": 4, "eat_anything": 5}
const BELLY_ORDER: Array[String] = ["star_blood", "eat_anything", "slow_burn", "stone_gut"]
## The belly looks that belong to an energy, not to a gut.
const ENERGY_BELLIES: Array[String] = ["star_blood", "slow_burn"]
const LEAVES := 6
const HINT_RADIUS := 0.045


static func add_metabolism(s: VolumeSculpt, top: float) -> void:
	s.use("back")
	if s.has("twin_humps"):
		for hump: Vector2 in [Vector2(0.16, 0.31), Vector2(-0.32, 0.29)]:
			s.ellipsoid(Vector3(hump.x, s.y(1.13), 0), Vector3(0.2, hump.y, 0.21), s.skin, 0.13)
			s.ellipsoid(
				Vector3(hump.x - 0.02, s.y(1.13 + hump.y * 0.86), 0),
				Vector3(0.1, 0.07, 0.1),
				VolumeSculpt.mix(s.skin, s.dark, 0.55),
				0.06
			)
	if s.has("sun_sail"):
		_add_sail(s, top)
	if s.has("leaf_skin"):
		for i: int in LEAVES:
			var x := 0.34 - i * 0.17
			var h := top - 0.03 - absf(i - 2) * 0.03
			for j: int in 2:
				s.ellipsoid(
					Vector3(x - 0.05 - j * 0.05, s.y(h + 0.16 - j * 0.07), 0.17 * j + 0.05 * j),
					Vector3(0.075, 0.19 - j * 0.03, 0.022),
					LEAF_DARK if j == 1 else LEAF_LIGHT,
					0.015,
					VolumeSculpt.FLESH,
					0.35,
					-0.5 * j
				)
	s.use("belly")
	if s.has("brood_pouch"):
		_add_pouch(s)
	_add_belly(s)
	s.use("")
	if s.has("light_store"):
		if s.is_round:
			var reach := 1.1 if s.is_bell else 0.99
			for i: int in 6:
				var around: float = [0.1, 0.6, 1.15, 1.7, 2.3, 2.9][i]
				s.ball(
					s.on_sphere(around, 0.42 if i % 2 == 1 else 0.6, reach),
					0.062,
					HINT,
					0.02,
					VolumeSculpt.GLOWING
				)
		else:
			for i: int in 5:
				var x: float = [0.34, 0.12, -0.1, -0.32, -0.52][i]
				var at := Vector3(x, s.y(0.9 - (i % 2) * 0.06), 0.31 - (0.03 if i == 4 else 0.0))
				s.ball(at, 0.062, HINT, 0.02, VolumeSculpt.GLOWING)
	_add_hints(s)
	_add_pushed_off_belly(s)
	s.features[8] = BELLY_LOOK.get(_strongest_belly(s), -1) + 1


## An energy that lost the belly to a gut shows as a row of marks high on the flanks instead.
static func _add_pushed_off_belly(s: VolumeSculpt) -> void:
	if not _gut_has_belly(s):
		return
	var lost := ""
	for id: String in ENERGY_BELLIES:
		if s.has(id):
			lost = id
			break
	if lost.is_empty():
		return
	var tint := STAR_DOT if lost == "star_blood" else EMBER
	for i: int in 4:
		var at := Vector3(0.24 - i * 0.2, s.y(0.97), 0.2)
		if s.is_round:
			at = s.on_sphere(0.4 + i * 0.5, 0.75, 1.0)
		elif s.stands:
			at = Vector3(-0.1, 1.5 - i * 0.12, 0.22)
		s.ball(at, 0.05, tint, 0.02, VolumeSculpt.GLOWING)


## The lower Metabolism traits, as small faint lights in a row across the chest.
static func _add_hints(s: VolumeSculpt) -> void:
	for i: int in s.hints.size():
		var at := Vector3(0.38 - i * 0.1, s.y(0.66), 0.3)
		if s.is_round:
			at = s.on_sphere(0.9 + i * 0.25, -0.1, 1.0)
		elif s.stands:
			at = Vector3(0.24, 1.38 - i * 0.1, 0.24)
		s.ball(at, HINT_RADIUS, HINT, 0.01, VolumeSculpt.GLOWING)


## On a creature of the part trees, a gut wins the belly over an energy that paints it.
static func _strongest_belly(s: VolumeSculpt) -> String:
	var gut_has_belly := _gut_has_belly(s)
	for id: String in BELLY_ORDER:
		if s.has(id) and not (gut_has_belly and ENERGY_BELLIES.has(id)):
			return id
	return ""


static func _gut_has_belly(s: VolumeSculpt) -> bool:
	return s.of_parts and (not s.gut.is_empty() or s.has("stone_gut"))


static func _add_belly(s: VolumeSculpt) -> void:
	match _strongest_belly(s):
		"stone_gut":
			var stones: Array[Vector4] = [
				Vector4(0.1, 0.55, 0.33, 0.1),
				Vector4(-0.09, 0.5, 0.35, 0.12),
				Vector4(-0.28, 0.57, 0.32, 0.09),
				Vector4(-0.02, 0.68, 0.36, 0.075)
			]
			for i: int in stones.size():
				var stone := stones[i]
				s.ellipsoid(
					Vector3(stone.x, s.y(stone.y), stone.z),
					Vector3(stone.w, stone.w * 0.8, 0.05),
					STONES[i],
					0.012,
					VolumeSculpt.HORNY
				)
		"slow_burn":
			s.ellipsoid(
				Vector3(-0.06, s.y(0.58), 0.32), Vector3(0.27, 0.17, 0.07), EMBER_SHELL, 0.03
			)
			s.ellipsoid(
				Vector3(-0.06, s.y(0.56), 0.36),
				Vector3(0.18, 0.1, 0.05),
				EMBER,
				0.03,
				VolumeSculpt.GLOWING
			)
		"star_blood":
			s.ellipsoid(
				Vector3(-0.06, s.y(0.6), 0.28),
				Vector3(0.36, 0.25, 0.12),
				NIGHT_BELLY,
				0.03,
				VolumeSculpt.WET
			)
			var stars: Array[Vector2] = [
				Vector2(0.1, 0.7),
				Vector2(-0.16, 0.66),
				Vector2(-0.02, 0.54),
				Vector2(-0.3, 0.56),
				Vector2(0.14, 0.5),
				Vector2(-0.1, 0.78)
			]
			for i: int in stars.size():
				var at := Vector3(
					stars[i].x, s.y(stars[i].y), 0.385 - absf(stars[i].x + 0.06) * 0.12
				)
				s.ball(at, 0.016 + 0.008 * (i % 3), STAR_DOT, 0.002, VolumeSculpt.GLOWING)
		"eat_anything":
			s.ellipsoid(
				Vector3(-0.06, s.y(0.6), 0.32),
				Vector3(0.33, 0.15, 0.07),
				MAW,
				0.02,
				VolumeSculpt.WET
			)
			for i: int in 6:
				var x := 0.2 - i * 0.105
				var z := 0.37 - absf(x + 0.06) * 0.08
				s.cap(
					Vector3(x, s.y(0.735 - absf(x + 0.06) * 0.12), z),
					Vector3(x, s.y(0.61), z + 0.03),
					0.035,
					0.004,
					VolumeSculpt.HORN,
					0.004,
					VolumeSculpt.HORNY
				)
				s.cap(
					Vector3(x - 0.05, s.y(0.47 + absf(x + 0.01) * 0.12), z),
					Vector3(x - 0.05, s.y(0.58), z + 0.03),
					0.035,
					0.004,
					VolumeSculpt.HORN,
					0.004,
					VolumeSculpt.HORNY
				)


static func _add_sail(s: VolumeSculpt, top: float) -> void:
	var root := Vector3(-0.1, s.y(top - 0.14), 0)
	var ribs: Array[Vector3] = [
		Vector3(-0.52, s.y(top - 0.1), 0),
		Vector3(-0.62, s.y(top + 0.42), 0),
		Vector3(-0.3, s.y(top + 0.78), 0),
		Vector3(0.06, s.y(top + 0.8), 0),
		Vector3(0.34, s.y(top + 0.48), 0),
		Vector3(0.3, s.y(top - 0.06), 0)
	]
	for i: int in ribs.size():
		s.cap(root, ribs[i], 0.04, 0.018, SAIL_RIB, 0.03)
		if i > 0:
			s.triangle(root, ribs[i - 1], ribs[i], 0.016, SAIL)


static func _add_pouch(s: VolumeSculpt) -> void:
	s.ellipsoid(Vector3(-0.05, s.y(0.53), 0.3), Vector3(0.3, 0.22, 0.14), s.belly, 0.05)
	s.ellipsoid(
		Vector3(-0.05, s.y(0.69), 0.39),
		Vector3(0.22, 0.035, 0.06),
		VolumeSculpt.mix(s.skin, s.dark, 0.6),
		0.02
	)
	s.ball(Vector3(-0.03, s.y(0.79), 0.42), 0.105, s.skin, 0.02)
	s.ball(Vector3(0.05, s.y(0.76), 0.48), 0.05, VolumeSculpt.mix(s.skin, s.belly, 0.5), 0.03)
	for x: float in [0.03, -0.07]:
		s.ball(Vector3(x, s.y(0.83), 0.505), 0.022, VolumeSculpt.INK, 0.002, VolumeSculpt.WET)
	for ear: Vector2 in [Vector2(-0.09, 0.9), Vector2(0.02, 0.91)]:
		s.ellipsoid(Vector3(ear.x, s.y(ear.y), 0.4), Vector3(0.025, 0.065, 0.025), s.skin, 0.02)
