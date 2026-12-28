## The new creature's eyes, ears and feelers, with the Senses answers, from build() of
## Beast in research/evolution-sketch.html. Without a trait that sees, it has no eyes.
##
##   VolumeSenses.add_senses(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const EYE_WHITE := Color("fdfaf0")
const NIGHT_EYE := Color("d8f53a")
const HAWK_EYE := Color("ffb21f")
const STAR_EYE := Color("1b1846")
const STAR_DOTS := Color("fff3a3")
const PUPIL := Color("1a1220")
const STORM_LID := Color("ead09c")
const INNER_EAR := Color("f2a48f")
const COOL_EAR := Color("ff9d86")
const WHISKER := Color("fff6e2")
const FEELER_TIP := Color("ffd84d")
const SOUND_RINGS: Array[Color] = [Color("8fd6ff"), Color("4aa3ea"), Color("2f6fc4")]
const THIRD_EYE := Color("c79bff")
const THROAT := Color("f58ba0")
const SPARK := Color("ffe14a")
const MIND: Array[Color] = [Color("f0b3ff"), Color("c08bff")]
const ECHO := Color("7fd4ff")
const CREST := Color("f3dcae")
const HEAT_PIT := Color("5a1420")
const HEAT_GLOW := Color("ff4a2a")
const NOSE_TIP := Color("ff8f86")
## Night Eyes: very large dark eyes inside a bright ring.
const NIGHT_RING := Color("9ff0ff")
const NIGHT_DARK := Color("141a3a")
const NIGHT_EYES_SCALE := 1.5
## The Prism path sees: each of its steps gives the pair of eyes.
const PRISM: Array[String] = [
	"shaded_eyes", "prism_eyes", "bent_sight", "mirror_eyes", "light_weaver"
]


static func add_senses(s: VolumeSculpt) -> void:
	if s.has("eight_eyes"):
		_add_eight_eyes(s)
	_add_pair_eyes(s)
	_add_ears(s)
	_add_feelers(s)
	_add_sense_answers(s)


static func _add_pair_eyes(s: VolumeSculpt) -> void:
	var hawk := s.has("hawk_sight")
	var star := s.has("star_sight")
	var night := s.answer("hunters", "senses") > 0
	var lids := s.answer("storm", "senses") > 1
	var sleepy := s.answer("famine", "metabolism") > 0
	var prism := PRISM.any(func(id: String) -> bool: return s.has(id))
	var dark_eyes := s.has("night_eyes")
	var sees := s.has("big_eyes") or hawk or star or night or lids or prism
	if not (sees or dark_eyes or s.has("eyestalks")):
		if sleepy:
			s.curve(
				[s.on_head(0.1, 0.06, 0.28), s.on_head(0.18, 0, 0.3), s.on_head(0.25, 0.07, 0.24)],
				0.014,
				0.01,
				VolumeSculpt.INK,
				0.004,
				VolumeSculpt.HORNY,
				4
			)
		return
	var eyes := eye_places(s)
	var r := eye_radius(s)
	var iris := EYE_WHITE
	if dark_eyes:
		iris = NIGHT_RING
	elif star:
		iris = STAR_EYE
	elif night:
		iris = NIGHT_EYE
	elif hawk:
		iris = HAWK_EYE
	var lid := 0.55
	if dark_eyes:
		lid = 0.8
	elif hawk:
		lid = 0.25
	elif sleepy:
		lid = -0.02
	elif lids:
		lid = 0.1
	for eye: Array in eyes:
		var c: Vector3 = eye[0]
		var d: Vector3 = eye[1]
		s.ball(c, r * 1.16, VolumeSculpt.mix(s.skin, s.dark, 0.5), 0.025)
		var shine := VolumeSculpt.GLOWING if dark_eyes else VolumeSculpt.WET
		s.ball(_on_eye(c, d, r, 0.18), r, iris, 0.004, shine)
		if dark_eyes:
			s.ball(_on_eye(c, d, r, 0.36), r * 0.84, NIGHT_DARK, 0.002, VolumeSculpt.WET)
		elif star:
			for dot: Vector3 in [
				Vector3(0.98, 0.3, 0.24), Vector3(1.02, -0.35, 0.14), Vector3(1.1, 0, 0.1)
			]:
				s.ball(
					_on_eye(c, d, r, dot.x, dot.y),
					r * dot.z,
					STAR_DOTS,
					0.002,
					VolumeSculpt.GLOWING
				)
		elif night:
			s.ellipsoid(
				_on_eye(c, d, r, 0.82),
				Vector3(r * 0.16, r * 0.72, r * 0.4),
				VolumeSculpt.INK,
				0.002,
				VolumeSculpt.WET,
				0,
				0.6
			)
		else:
			s.ball(
				_on_eye(c, d, r, 0.62),
				r * (0.56 if hawk else 0.68),
				VolumeSculpt.INK,
				0.002,
				VolumeSculpt.WET
			)
		s.ball(
			_on_eye(c, d, r, 1.12, 0.38), r * 0.2, VolumeSculpt.WHITE, 0.001, VolumeSculpt.GLOWING
		)
		var top := _on_eye(c, d, r, 0.1)
		s.dome(top, Vector3.ONE * r * 1.2, top.y + r * lid, STORM_LID if lids else s.skin, 0.01)
		if hawk and not s.is_round:
			s.cap(s.on_head(-0.02, 0.27, 0.2), s.on_head(0.3, 0.13, 0.23), 0.05, 0.03, s.dark, 0.02)


## How big each eye of the pair is. Every part drawn on an eye takes its size from here.
static func eye_radius(s: VolumeSculpt) -> float:
	var r := 0.074 * 1.38 if s.is_round else (0.105 if s.has("hawk_sight") else 0.1) * s.head_scale
	var night := s.answer("hunters", "senses") > 0
	if s.has("night_eyes"):
		r *= NIGHT_EYES_SCALE
	return r * (1.3 if night else 1.0) * s.eye_scale


## Where the pair of eyes sits, each as [centre, the way it looks]. Eyestalks lift them.
static func eye_places(s: VolumeSculpt) -> Array[Array]:
	var places := eye_roots(s)
	if s.has("eyestalks"):
		for place: Array in places:
			place[0] += stalk_reach(s)
	return places


## Where the pair of eyes sits on the head, before any stalk lifts it.
static func eye_roots(s: VolumeSculpt) -> Array[Array]:
	if s.is_round:
		var reach := 1.03 if s.is_bell else 0.93
		return [
			[s.on_sphere(0.42, 0.38, reach), Vector3(cos(0.55), 0.08, sin(0.55))],
			[s.on_sphere(1.55, 0.38, reach), Vector3(cos(1.45), 0.08, sin(1.45))]
		]
	return [[s.on_head(0.13, 0.09, 0.235), Vector3(0.6, 0.06, 0.79)]]


## How far an eyestalk lifts its eye off the head.
static func stalk_reach(s: VolumeSculpt) -> Vector3:
	return Vector3(0.1, 0.46, 0.1) * s.head_scale


## A point on an eye of radius r at c that looks along d: k along the look, up above it.
static func _on_eye(c: Vector3, d: Vector3, r: float, k: float, up: float = 0.0) -> Vector3:
	return Vector3(c.x + d.x * r * k - up * 0.3 * r, c.y + (d.y * k + up) * r, c.z + d.z * r * k)


static func _add_eight_eyes(s: VolumeSculpt) -> void:
	var eyes: Array[Array] = [
		[s.on_head(0.16, 0.1, 0.225), 0.095],
		[s.on_head(0.25, 0.17, 0.1), 0.075],
		[s.on_head(0, 0.17, 0.215), 0.065],
		[s.on_head(0.1, 0.27, 0.1), 0.055]
	]
	if s.is_round:
		var reach := 1.06 if s.is_bell else 0.97
		eyes = [
			[s.on_sphere(0.35, 0.45, reach), 0.1],
			[s.on_sphere(0.8, 0.55, reach), 0.075],
			[s.on_sphere(1.2, 0.45, reach), 0.1],
			[s.on_sphere(0.78, 0.3, reach), 0.05]
		]
	for eye: Array in eyes:
		var c: Vector3 = eye[0]
		var size: float = eye[1] * s.eye_scale
		var hs := s.head_scale
		s.ball(c, size * 1.12 * hs, VolumeSculpt.mix(s.skin, s.dark, 0.6), 0.02)
		s.ball(c + Vector3(0.02, 0.012, 0.03), size * hs, PUPIL, 0.003, VolumeSculpt.WET)
		var shine := c + Vector3(size * 0.55 + 0.02, size * 0.5, size * 0.75)
		s.ball(shine, size * 0.2, VolumeSculpt.WHITE, 0.001, VolumeSculpt.GLOWING)


static func _add_ear(
	s: VolumeSculpt, x: float, z: float, tip: Vector3, size: float, inner: Color = INNER_EAR
) -> void:
	var a := s.on_head(x, 0.22, z)
	var b := s.on_head(x + tip.x * 0.45 * size, 0.22 + tip.y * 0.45 * size, z + tip.z * 0.45 * size)
	var m := (a + b) / 2.0
	s.cap(a, m, 0.06 * size, 0.115 * size, s.skin, 0.05)
	s.cap(m, b, 0.115 * size, 0.03 * size, s.skin, 0.02)
	var n := Vector3(0.06, 0.01, 0.075)
	s.cap(
		m + n - (b - a) * 0.15,
		m + n * 0.75 + (b - a) * 0.25,
		0.062 * size,
		0.03 * size,
		inner,
		0.015
	)


static func _add_ears(s: VolumeSculpt) -> void:
	if s.has("turning_ears"):
		_add_ear(s, -0.1, 0.18, Vector3(0.35, 0.6, 0.75), 1.15)
		_add_ear(s, -0.16, 0.14, Vector3(-0.85, 0.55, 0.3), 1.15)
	elif s.has("big_ears"):
		_add_ear(s, -0.1, 0.16, Vector3(-0.25, 0.95, 0.3), 1.15)
	if s.has("world_hearing"):
		for tip: Vector3 in [
			Vector3(-0.2, 1, 0.1),
			Vector3(-0.75, 0.7, 0.45),
			Vector3(-0.9, 0.15, 0.7),
			Vector3(0.25, 0.9, 0.5)
		]:
			_add_ear(s, -0.1, 0.12, tip, 1.3)
	if s.has("sound_map"):
		for i: int in 3:
			s.curve(
				[
					s.on_head(0.2 - i * 0.16, 0.27, 0),
					s.on_head(0.12 - i * 0.17, 0.42 + i * 0.03, 0.16),
					s.on_head(-0.02 - i * 0.13, 0.24, 0.31)
				],
				0.03,
				0.022,
				SOUND_RINGS[i],
				0.01,
				VolumeSculpt.GLOWING,
				5
			)
	if s.has("deep_call"):
		s.ellipsoid(
			s.on_head(0.14, -0.34), Vector3(0.25, 0.2, 0.26), THROAT, 0.04, VolumeSculpt.WET
		)
	var cool := s.answer("heat", "senses")
	if cool > 0:
		var root := s.on_head(-0.12, 0.16, 0.24)
		var tips: Array[Vector3] = [
			s.on_head(-0.42, 0.32, 0.62),
			s.on_head(-0.58, 0.02, 0.78),
			s.on_head(-0.5, -0.3, 0.7),
			s.on_head(-0.28, -0.36, 0.46)
		]
		for i: int in tips.size():
			s.cap(root, tips[i], 0.045, 0.016, s.skin, 0.03)
			if i > 0:
				s.triangle(root, tips[i - 1], tips[i], 0.016, COOL_EAR)
	if cool > 1:
		s.cap(s.on_head(0.02, 0.26, 0), s.on_head(0.02, 0.26, 0.2), 0.07, 0.07, s.dark, 0.04)
		s.ellipsoid(
			s.on_head(0.22, 0.27),
			Vector3(0.3, 0.035, 0.34),
			s.dark,
			0.03,
			VolumeSculpt.FLESH,
			-0.12
		)


static func _add_feelers(s: VolumeSculpt) -> void:
	if s.has("long_whiskers"):
		for u: float in [0.09, 0.0, -0.09]:
			s.curve(
				[
					s.on_head(0.36, -0.08 + u * 0.4, 0.13),
					s.on_head(0.55, -0.02 + u * 1.6, 0.34),
					s.on_head(0.62, -0.1 + u * 3.4, 0.62)
				],
				0.016,
				0.004,
				WHISKER,
				0.004,
				VolumeSculpt.HORNY,
				5
			)
	if s.has("long_feelers"):
		s.curve(
			[
				s.on_head(0.06, 0.26, 0.1),
				s.on_head(0.05, 0.85, 0.18),
				s.on_head(0.5, 0.98, 0.34),
				s.on_head(0.68, 0.66, 0.42)
			],
			0.035,
			0.02,
			VolumeSculpt.ACCENT,
			0.03,
			VolumeSculpt.FLESH,
			8
		)
		s.ball(s.on_head(0.68, 0.64, 0.42), 0.06, FEELER_TIP, 0.02, VolumeSculpt.GLOWING)
	if s.has("smell_horn"):
		s.curve(
			[s.on_head(0.34, 0, 0), s.on_head(0.56, 0.18, 0), s.on_head(0.5, 0.62, 0)],
			0.12,
			0.012,
			VolumeSculpt.HORN,
			0.05,
			VolumeSculpt.HORNY,
			6
		)
		for t: float in [0.2, 0.42, 0.62]:
			var ring := 0.11 - t * 0.09
			s.ellipsoid(
				s.on_head(0.36 + t * 0.24, 0.04 + t * 0.38),
				Vector3(ring, 0.02, ring),
				VolumeSculpt.ACCENT,
				0.01,
				VolumeSculpt.HORNY,
				-0.6
			)
	if s.has("third_eye"):
		var c := s.on_head(0.22, 0.24)
		s.ball(c, 0.105, VolumeSculpt.mix(s.skin, s.dark, 0.5), 0.03)
		s.ball(c + Vector3(0.035, 0.035, 0.02), 0.09, THIRD_EYE, 0.004, VolumeSculpt.WET)
		s.ball(c + Vector3(0.085, 0.075, 0.045), 0.045, VolumeSculpt.INK, 0.002, VolumeSculpt.WET)
		s.ball(
			c + Vector3(0.09, 0.12, 0.05), 0.016, VolumeSculpt.WHITE, 0.001, VolumeSculpt.GLOWING
		)
	if s.has("spark_sense"):
		for dot: Vector2 in [Vector2(0, 0), Vector2(-0.13, 0.03), Vector2(-0.05, -0.12)]:
			s.ball(
				s.on_head(0.05 + dot.x, dot.y - 0.04, 0.28 - absf(dot.x) * 0.3),
				0.034,
				SPARK,
				0.008,
				VolumeSculpt.GLOWING
			)
		for bolt: Vector3 in [Vector3(0.1, 0.28, 0.1), Vector3(-0.12, 0.28, 0.12)]:
			var q: Array[Vector3] = [
				s.on_head(bolt.x, bolt.y, bolt.z),
				s.on_head(bolt.x + 0.1, bolt.y + 0.14, bolt.z + 0.05),
				s.on_head(bolt.x - 0.02, bolt.y + 0.2, bolt.z + 0.05),
				s.on_head(bolt.x + 0.1, bolt.y + 0.38, bolt.z + 0.1)
			]
			for j: int in 3:
				s.cap(q[j], q[j + 1], 0.026, 0.016, SPARK, 0.004, VolumeSculpt.GLOWING)
	if s.has("mind_touch"):
		for i: int in 2:
			var r := 0.46 + i * 0.14
			for j: int in 11:
				var t := j / 10.0 * PI - PI / 2
				s.ball(
					s.on_head(-0.05 - i * 0.1, 0.05 + sin(t) * r, cos(t) * r),
					0.034 - i * 0.008,
					MIND[i],
					0.002,
					VolumeSculpt.GLOWING
				)


static func _add_sense_answers(s: VolumeSculpt) -> void:
	if s.answer("hunters", "senses") > 1:
		for i: int in 3:
			var r := 0.18 + i * 0.12
			for j: int in 4:
				var t := -0.7 + j * 0.35
				s.cap(
					_on_echo(s, r, t),
					_on_echo(s, r, t + 0.35),
					0.02 - i * 0.003,
					0.02 - i * 0.003,
					ECHO,
					0.002,
					VolumeSculpt.GLOWING
				)
	if s.answer("storm", "senses") == 1:
		s.curve(
			[s.on_head(0, 0.27, 0.12), s.on_head(-0.06, 0.6, 0.2), s.on_head(-0.3, 0.72, 0.34)],
			0.022,
			0.012,
			s.dark,
			0.02,
			VolumeSculpt.FLESH,
			5
		)
		for i: int in 7:
			var t := 0.3 + i * 0.11
			var x := -0.04 - t * t * 0.28
			var h := 0.27 + t * 0.5
			for side: float in [-1.0, 1.0]:
				s.cap(
					s.on_head(x, h, 0.12 + t * 0.2),
					s.on_head(x - 0.14 + side * 0.09, h + 0.1, 0.12 + t * 0.2 + side * 0.06),
					0.018,
					0.004,
					CREST,
					0.008
				)
	var pits := s.answer("cold", "senses")
	if pits > 0:
		for pit: Vector3 in [
			Vector3(0.3, 0, 0.17), Vector3(0.4, -0.05, 0.13), Vector3(0.2, 0.02, 0.235)
		]:
			s.ellipsoid(s.on_head(pit.x, pit.y, pit.z), Vector3(0.045, 0.04, 0.045), HEAT_PIT, 0.01)
			s.ball(
				s.on_head(pit.x + 0.012, pit.y, pit.z + 0.02),
				0.024,
				HEAT_GLOW,
				0.004,
				VolumeSculpt.GLOWING
			)
	if pits > 1:
		s.ellipsoid(
			s.on_head(0.06, 0.08, 0.12), Vector3(0.26, 0.13, 0.21), VolumeSculpt.WHITE, 0.03
		)
	var nose := s.answer("famine", "senses")
	if nose > 0:
		s.curve(
			[
				s.on_head(0.34, -0.08),
				s.on_head(0.72, -0.02),
				s.on_head(0.6, -0.5),
				s.on_head(0.9, -0.58)
			],
			0.13,
			0.05,
			s.skin,
			0.07,
			VolumeSculpt.FLESH,
			8
		)
		if nose > 1:
			for side: float in [1.0, -1.0]:
				s.ellipsoid(
					s.on_head(0.95, -0.57 + side * 0.07, 0.03),
					Vector3(0.1, 0.035, 0.05),
					NOSE_TIP,
					0.02,
					VolumeSculpt.FLESH,
					side * 0.6
				)
		else:
			s.ball(s.on_head(0.945, -0.58), 0.035, VolumeSculpt.INK, 0.01, VolumeSculpt.WET)


static func _on_echo(s: VolumeSculpt, r: float, t: float) -> Vector3:
	return s.on_head(0.5 + r * cos(t) * 0.9, -0.08 + r * sin(t), 0.05 + r * 0.1)
