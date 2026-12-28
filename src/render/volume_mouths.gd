## What each food of the part trees does to the mouth and the face, as the concept's
## "Each part of the Metabolism has its own place" says: the food shows on the mouth. Garden
## Back grows on the back, and Lightning Eater stands on the head.
##
##   VolumeMouths.add_mouths(sculpt, VolumeAnswers.back_top(sculpt))
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const LIP := Color("8a3a3f")
const TONGUE := Color("f2788e")
const STONE_TONGUE := Color("9a989c")
const SHOOT := Color("5fae4a")
const BERRY := Color("e0283a")
const TRAP := Color("6cc24a")
const TRAP_INSIDE := Color("c8364a")
const ROD := Color("7c7f8c")
const BOLT := Color("fff36a")
const TUBE := Color("e8a64a")
const IVORY := Color("f4d98a")
const FANG := Color("fbf6ec")
const BEAK := Color("4a3a32")
const STEEL := Color("c9d3de")
const METAL_TEETH := 5
const TRAP_TEETH := 5
const SHOOTS := 5


static func add_mouths(s: VolumeSculpt, top: float) -> void:
	if s.has("grazing_mouth"):
		_add_grazing_mouth(s)
	if s.has("bug_snapper"):
		_add_bug_snapper(s)
	if s.has("rock_licker"):
		_add_rock_licker(s)
	if s.has("garden_back"):
		_add_garden_back(s, top)
	if s.has("trap_leaf"):
		_add_trap_leaf(s)
	if s.has("lightning_eater"):
		_add_lightning_rod(s)
	if s.has("flower_drinker"):
		_add_drinking_tube(s)
	if s.has("wood_grinder"):
		_add_front_teeth(s)
	if s.has("blood_drinker"):
		_add_fangs(s)
	if s.has("shell_cracker"):
		_add_beak(s)
	if s.has("metal_teeth"):
		_add_metal_teeth(s)


## A broad flat mouth: wide flat lips across the front of the snout.
static func _add_grazing_mouth(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	s.ellipsoid(s.on_head(0.44, -0.12), Vector3(0.1, 0.05, 0.24) * hs, LIP, 0.03)
	s.ellipsoid(s.on_head(0.44, -0.2), Vector3(0.1, 0.045, 0.22) * hs, LIP, 0.03)
	s.ellipsoid(s.on_head(0.5, -0.16), Vector3(0.04, 0.02, 0.2) * hs, VolumeSculpt.INK, 0.005)


## A long thin snout, and the tongue that comes out of it curled at the tip.
static func _add_bug_snapper(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var tip := s.on_head(0.86, -0.12)
	s.cap(s.on_head(0.3, -0.08), tip, 0.11 * hs, 0.045 * hs, s.skin, 0.06)
	s.curve(
		[
			tip,
			tip + Vector3(0.14, -0.02, 0) * hs,
			tip + Vector3(0.2, -0.16, 0) * hs,
			tip + Vector3(0.1, -0.2, 0) * hs
		],
		0.026 * hs,
		0.02 * hs,
		TONGUE,
		0.01,
		VolumeSculpt.WET,
		6
	)


## A wide grey tongue that hangs out of the mouth.
static func _add_rock_licker(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	s.cap(s.on_head(0.36, -0.16), s.on_head(0.52, -0.26), 0.07 * hs, 0.1 * hs, STONE_TONGUE, 0.03)
	s.ellipsoid(
		s.on_head(0.58, -0.42),
		Vector3(0.07, 0.2, 0.15) * hs,
		STONE_TONGUE,
		0.03,
		VolumeSculpt.WET,
		0.3
	)


## Green shoots and two red berries on the back.
static func _add_garden_back(s: VolumeSculpt, top: float) -> void:
	s.use("back")
	for i: int in SHOOTS:
		var x := 0.24 - i * 0.16
		var root := Vector3(x, s.y(top - 0.06), 0.04 * (i % 2))
		var end := root + Vector3(0.05 - 0.03 * (i % 2), 0.3 + 0.06 * (i % 3), 0.06)
		s.cap(root, end, 0.03, 0.018, SHOOT, 0.02)
		s.ellipsoid(end, Vector3(0.07, 0.11, 0.025), SHOOT, 0.015, VolumeSculpt.FLESH, -0.5)
	# On the middle line, so the shader mirror does not make each berry a pair.
	for berry: Vector2 in [Vector2(0.04, 0.16), Vector2(-0.26, 0.14)]:
		s.ball(Vector3(berry.x, s.y(top + berry.y), 0), 0.075, BERRY, 0.015, VolumeSculpt.WET)
	s.use("")


## The mouth between two green leaves, with white teeth along their edges.
static func _add_trap_leaf(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	s.ellipsoid(
		s.on_head(0.5, -0.16), Vector3(0.12, 0.08, 0.14) * hs, TRAP_INSIDE, 0.02, VolumeSculpt.WET
	)
	for side: float in [1.0, -1.0]:
		var leaf := s.on_head(0.56, -0.16 + side * 0.14)
		s.ellipsoid(
			leaf, Vector3(0.24, 0.05, 0.2) * hs, TRAP, 0.02, VolumeSculpt.MEMBRANE, side * 0.35
		)
		for i: int in TRAP_TEETH:
			var z := 0.04 * i
			var edge := s.on_head(0.76 - z * 0.6, -0.16 + side * 0.1, z)
			s.cap(
				edge,
				edge + Vector3(0.02, -side * 0.08, 0) * hs,
				0.022 * hs,
				0.004,
				VolumeSculpt.HORN,
				0.004,
				VolumeSculpt.HORNY
			)


## A tall rod on the head that branches near the top, with a bright tip.
static func _add_lightning_rod(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var fork := s.on_head(0.0, 0.7)
	var tip := s.on_head(0.04, 1.02)
	s.cap(s.on_head(-0.02, 0.26), fork, 0.05 * hs, 0.035 * hs, ROD, 0.03, VolumeSculpt.METAL)
	s.cap(fork, tip, 0.035 * hs, 0.025 * hs, ROD, 0.01, VolumeSculpt.METAL)
	for branch: Vector3 in [Vector3(0.18, 0.2, 0.06), Vector3(-0.16, 0.16, 0.1)]:
		var end := fork + branch * hs
		s.cap(fork, end, 0.025 * hs, 0.015 * hs, ROD, 0.01, VolumeSculpt.METAL)
		s.ball(end, 0.035 * hs, BOLT, 0.005, VolumeSculpt.GLOWING)
	s.ball(tip, 0.07 * hs, BOLT, 0.005, VolumeSculpt.GLOWING)
	s.halo_last()


## A long thin tube to drink with, a little wider at its open end.
static func _add_drinking_tube(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	var end := s.on_head(1.02, -0.2)
	s.cap(s.on_head(0.4, -0.1), end, 0.05 * hs, 0.028 * hs, TUBE, 0.03, VolumeSculpt.HORNY)
	s.cap(
		end,
		end + Vector3(0.06, -0.01, 0) * hs,
		0.028 * hs,
		0.05 * hs,
		TUBE,
		0.01,
		VolumeSculpt.HORNY
	)


## Two big flat front teeth below the snout.
static func _add_front_teeth(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	s.ellipsoid(
		s.on_head(0.52, -0.3, 0.05),
		Vector3(0.04, 0.16, 0.05) * hs,
		IVORY,
		0.005,
		VolumeSculpt.HORNY
	)


## Two thin long fangs hanging from the upper jaw.
static func _add_fangs(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	s.cap(
		s.on_head(0.46, -0.14, 0.08),
		s.on_head(0.5, -0.52, 0.08),
		0.04 * hs,
		0.004,
		FANG,
		0.004,
		VolumeSculpt.HORNY
	)


## A short, heavy beak in front of the face.
static func _add_beak(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	s.cap(
		s.on_head(0.32, -0.04),
		s.on_head(0.66, -0.2),
		0.17 * hs,
		0.03 * hs,
		BEAK,
		0.04,
		VolumeSculpt.HORNY
	)
	s.cap(
		s.on_head(0.32, -0.2),
		s.on_head(0.54, -0.26),
		0.12 * hs,
		0.03 * hs,
		BEAK,
		0.03,
		VolumeSculpt.HORNY
	)


## A row of shining metal teeth along the jaw.
static func _add_metal_teeth(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	for i: int in METAL_TEETH:
		var z := 0.05 * i
		var root := s.on_head(0.5 - z * 0.7, -0.14, z)
		s.cap(
			root,
			root + Vector3(0.01, -0.16, 0.01) * hs,
			0.04 * hs,
			0.012 * hs,
			STEEL,
			0.004,
			VolumeSculpt.METAL
		)
