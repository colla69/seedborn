## The senses of the part trees that grow on the head: the eyestalks, the drum skin and
## the fan ears, the long trunk and the star nose, and the feather feelers. Night Eyes and
## where the stalks lift the eyes to live with the other eyes in volume_senses.gd.
##
##   VolumePartSenses.add_senses(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeSenses := preload("res://src/render/volume_senses.gd")

const DRUM := Color("f1dfb8")
const FAN_INSIDE := Color("f7a99a")
const VEIN := Color("b8344a")
const STAR_NOSE := Color("ff8fb4")
const GRIP := Color("ff9d86")
const FEATHER := Color("fff1c9")
const FEATHER_SHAFT := Color("d8803a")
## Star Nose: eight feelers around the nose. The shader mirrors the side that faces the
## camera, so five drawn from top to bottom make eight.
const STAR_FEELERS := 5
const DRUM_RIM_PIECES := 10
const FEATHER_BARBS := 6


static func add_senses(s: VolumeSculpt) -> void:
	if s.has("eyestalks"):
		_add_stalks(s)
	if s.has("drum_skin"):
		_add_drum(s)
	if s.has("fan_ears"):
		_add_fan_ears(s)
	if s.has("long_trunk"):
		_add_trunk(s)
	if s.has("star_nose"):
		_add_star_nose(s)
	if s.has("feather_feelers"):
		_add_feathers(s)


## Each eye on a long stalk, from where it sat on the head up to where the stalk lifts it.
static func _add_stalks(s: VolumeSculpt) -> void:
	var lift := VolumeSenses.stalk_reach(s)
	var r := VolumeSenses.eye_radius(s)
	for root: Array in VolumeSenses.eye_roots(s):
		var base: Vector3 = root[0]
		var bend := base + Vector3(lift.x * 0.1, lift.y * 0.55, lift.z * 0.6)
		s.curve([base, bend, base + lift], r * 0.5, r * 0.36, s.skin, 0.04, VolumeSculpt.FLESH, 4)


## A round tight skin on each side of the head, inside a darker rim.
static func _add_drum(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var centre := s.on_head(-0.08, 0.02, 0.3)
	var radius := 0.15 * hs
	s.ellipsoid(centre, Vector3(radius, radius, 0.03 * hs), DRUM, 0.01, VolumeSculpt.MEMBRANE)
	var rim := VolumeSculpt.mix(s.skin, s.dark, 0.6)
	for i: int in DRUM_RIM_PIECES:
		var from := TAU * i / DRUM_RIM_PIECES
		var to := TAU * (i + 1) / DRUM_RIM_PIECES
		s.cap(
			centre + Vector3(cos(from), sin(from), 0.15) * radius,
			centre + Vector3(cos(to), sin(to), 0.15) * radius,
			0.03 * hs,
			0.03 * hs,
			rim,
			0.01
		)


## Two thin ears as large as the head, with red veins running out from the root.
static func _add_fan_ears(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var root := s.on_head(-0.12, 0.14, 0.22)
	var middle := s.on_head(-0.3, 0.36, 0.5)
	s.ellipsoid(middle, Vector3(0.3, 0.34, 0.03) * hs, s.skin, 0.03, VolumeSculpt.FLESH, 0.3, -0.5)
	s.ellipsoid(
		middle + Vector3(0.03, 0.0, 0.03) * hs,
		Vector3(0.24, 0.28, 0.02) * hs,
		FAN_INSIDE,
		0.01,
		VolumeSculpt.MEMBRANE,
		0.3,
		-0.5
	)
	s.cap(root, middle, 0.08 * hs, 0.05 * hs, s.skin, 0.06)
	for tip: Vector3 in [
		Vector3(-0.46, 0.62, 0.6), Vector3(-0.56, 0.36, 0.7), Vector3(-0.2, 0.62, 0.58)
	]:
		s.cap(
			middle + Vector3(0.05, -0.04, 0.05) * hs,
			s.on_head(tip.x, tip.y, tip.z),
			0.014 * hs,
			0.006 * hs,
			VEIN,
			0.004
		)


## A long trunk that bends down from the snout and ends in a grip of two fingers.
static func _add_trunk(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var end := s.on_head(0.98, -0.62)
	s.curve(
		[s.on_head(0.4, -0.06), s.on_head(0.86, 0.0), s.on_head(1.0, -0.34), end],
		0.13 * hs,
		0.06 * hs,
		s.skin,
		0.06,
		VolumeSculpt.FLESH,
		8
	)
	for finger: Vector3 in [Vector3(0.1, -0.04, 0.05), Vector3(0.02, -0.12, 0.05)]:
		s.cap(end, end + finger * hs, 0.045 * hs, 0.025 * hs, GRIP, 0.02)


## A ring of eight short pink feelers around the tip of the nose.
static func _add_star_nose(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var centre := s.on_head(0.5, -0.07)
	s.ball(centre, 0.06 * hs, STAR_NOSE, 0.02)
	for i: int in STAR_FEELERS:
		var angle := PI * i / (STAR_FEELERS - 1) - PI / 2
		var out := Vector3(0, sin(angle), cos(angle))
		s.cap(
			centre + out * 0.06 * hs,
			centre + (out * 0.17 + Vector3(0.1, 0, 0)) * hs,
			0.03 * hs,
			0.02 * hs,
			STAR_NOSE,
			0.01
		)


## Two wide feathers above the eyes: a shaft, and barbs on both sides of it.
static func _add_feathers(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var shaft: Array[Vector3] = [
		s.on_head(0.12, 0.26, 0.14), s.on_head(0.18, 0.7, 0.22), s.on_head(-0.12, 0.96, 0.3)
	]
	s.curve(shaft, 0.025 * hs, 0.012 * hs, FEATHER_SHAFT, 0.01, VolumeSculpt.HORNY, 5)
	for i: int in FEATHER_BARBS:
		var t := 0.3 + 0.7 * i / (FEATHER_BARBS - 1)
		var at := VolumeSculpt.bezier(shaft, t)
		var width := (0.2 - absf(t - 0.65) * 0.25) * hs
		for side: float in [-1.0, 1.0]:
			s.cap(
				at,
				at + Vector3(side * width, -0.06 * hs, side * width * 0.2),
				0.035 * hs,
				0.012 * hs,
				FEATHER,
				0.02
			)
