## The new creature's traits of the six paths that need a rock in the ground: Shards,
## Roots and Weaver on the Body tree, Compass on Senses, Spark and Brew on Metabolism.
## Body and Senses parts add up step by step; a Metabolism part shows only while its trait
## is the highest one, as in volume_metabolism.gd. Light, fire and lightning glow.
## Parts are drawn for a walker and move onto the other plans by the frames.
##
##   VolumeRockPaths.add_rock_paths(sculpt, top)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const CRYSTAL := Color("bfe8f2")
const CRYSTAL_DEEP := Color("6fb8d6")
const GLINT := Color("f4fdff")
const BARK := Color("5e4029")
const LEAF := Color("6aa84f")
const POD := Color("b48a3c")
const THREAD := Color("e8eef0")
const IRON := Color("4a4d55")
const RUST := Color("a4532c")
const FIELD := Color("9fd8ff")
const COPPER := Color("c8743a")
const SPARK := Color("fff2a0")
const SULPHUR := Color("e3c93a")
const GAS := Color("c9d36a")
const BOIL := Color("ff8a2a")
const ACID := Color("b6e04a")

## How much higher and wider the camera looks for the traits that reach far from the body,
## as (zoom, height).
const CAMERA := {
	"crystal_spikes": Vector2(0.14, 0.08),
	"branch_arms": Vector2(0.3, 0.16),
	"walking_tree": Vector2(0.5, 0.3),
	"great_web": Vector2(0.4, 0.22),
	"thread_wings": Vector2(0.2, 0.1),
	"field_sight": Vector2(0.32, 0.18),
	"arc_spines": Vector2(0.18, 0.1),
	"charge_coils": Vector2(0.14, 0.08),
	"living_lightning": Vector2(0.4, 0.22),
	"gas_bladder": Vector2(0.14, 0.08),
}

## The feet of a walker, where the parts at the ground start.
const FEET: Array[Vector2] = [Vector2(0.36, 0.27), Vector2(-0.42, 0.27)]


static func add_rock_paths(s: VolumeSculpt, top: float) -> void:
	_add_shards(s, top)
	_add_roots(s, top)
	_add_weaver(s, top)
	_add_compass(s)
	_add_spark(s, top)
	_add_brew(s, top)
	s.use("")


## Draws what follows on the side of the trunk: the flank of a walker or a coil, the front
## of a star or a bell, where its back frame would hide it inside the round trunk.
static func _use_flank(s: VolumeSculpt) -> void:
	s.use("belly" if s.is_round else "back")


## The (zoom, height) the camera adds for the traits s holds.
static func camera_lift(s: VolumeSculpt) -> Vector2:
	var lift := Vector2.ZERO
	for id: String in CAMERA:
		if s.has(id):
			var more: Vector2 = CAMERA[id]
			lift = Vector2(maxf(lift.x, more.x), maxf(lift.y, more.y))
	return lift


static func _add_shards(s: VolumeSculpt, top: float) -> void:
	if s.has_whole_limb("shard_feet"):
		s.use("low")
		for foot: Vector2 in FEET:
			for i: int in 3:
				var at := Vector3(foot.x - 0.1 + i * 0.1, s.y(0.04), foot.y + 0.08)
				s.cap(
					at,
					at + Vector3(0.06 * (i - 1), 0.22 - absf(i - 1) * 0.06, 0.08),
					0.06,
					0.006,
					CRYSTAL_DEEP if i == 1 else CRYSTAL,
					0.01,
					VolumeSculpt.HORNY
				)
	if s.has("crystal_spikes"):
		s.use("back")
		for i: int in 5:
			var x := 0.22 - i * 0.15
			var tall := 0.26 - absf(i - 2) * 0.05
			s.cap(
				Vector3(x, s.y(top - 0.06), 0.04),
				Vector3(x - 0.06, s.y(top + tall), 0.06),
				0.07,
				0.004,
				CRYSTAL_DEEP if i % 2 == 0 else CRYSTAL,
				0.02,
				VolumeSculpt.HORNY
			)
	if s.has("clear_skin"):
		# A pane on the flank that shows the ribs under it.
		_use_flank(s)
		s.ellipsoid(
			Vector3(-0.08, s.y(0.8), 0.31),
			Vector3(0.34, 0.2, 0.05),
			VolumeSculpt.mix(s.skin, CRYSTAL, 0.8),
			0.03,
			VolumeSculpt.HORNY
		)
		for i: int in 4:
			var x := 0.14 - i * 0.14
			s.cap(
				Vector3(x, s.y(0.94), 0.35),
				Vector3(x - 0.04, s.y(0.66), 0.35),
				0.018,
				0.012,
				VolumeSculpt.mix(s.dark, CRYSTAL_DEEP, 0.3),
				0.004
			)
	if s.has("ringing_plates"):
		s.use("back")
		for i: int in 3:
			var x := 0.16 - i * 0.26
			s.triangle(
				Vector3(x + 0.1, s.y(top - 0.04), 0.2),
				Vector3(x - 0.1, s.y(top - 0.04), 0.2),
				Vector3(x, s.y(top + 0.22), 0.3),
				0.012,
				CRYSTAL,
				0.02,
				VolumeSculpt.HORNY
			)
	if s.has("facet_body"):
		_use_flank(s)
		var facets: Array[Vector3] = [
			Vector3(0.24, 0.6, 0.3),
			Vector3(-0.02, 0.98, 0.3),
			Vector3(-0.28, 0.6, 0.3),
			Vector3(-0.5, 0.96, 0.25)
		]
		for i: int in facets.size() - 1:
			var a := facets[i]
			var b := facets[i + 1]
			var low := Vector3((a.x + b.x) * 0.5, 0.78, 0.38)
			s.triangle(
				Vector3(a.x, s.y(a.y), a.z),
				Vector3(b.x, s.y(b.y), b.z),
				Vector3(low.x, s.y(low.y), low.z),
				0.01,
				CRYSTAL_DEEP if i % 2 == 0 else CRYSTAL,
				0.02,
				VolumeSculpt.HORNY
			)
		for glint: Vector3 in [Vector3(0.1, 0.92, 0.38), Vector3(-0.36, 0.86, 0.36)]:
			s.ball(
				Vector3(glint.x, s.y(glint.y), glint.z), 0.035, GLINT, 0.005, VolumeSculpt.GLOWING
			)


static func _add_roots(s: VolumeSculpt, top: float) -> void:
	if s.has_whole_limb("clinging_roots"):
		s.use("low")
		for foot: Vector2 in FEET:
			for side: float in [-1.0, 1.0]:
				var points: Array[Vector3] = [
					Vector3(foot.x, s.y(0.2), foot.y),
					Vector3(foot.x + side * 0.1, s.y(0.04), foot.y + 0.08),
					Vector3(foot.x + side * 0.28, s.y(0.02), foot.y + 0.16)
				]
				s.curve(points, 0.055, 0.012, BARK, 0.02, VolumeSculpt.HORNY, 3)
	if s.has("bark_hide"):
		s.use("back")
		for i: int in 4:
			s.ellipsoid(
				Vector3(0.2 - i * 0.2, s.y(top - 0.08 - (i % 2) * 0.08), 0.22),
				Vector3(0.1, 0.06, 0.12),
				VolumeSculpt.mix(BARK, s.dark, 0.3),
				0.02,
				VolumeSculpt.HORNY,
				0.4
			)
	if s.has_whole_limb("branch_arms"):
		s.use("back")
		for x: float in [0.18, -0.3]:
			var root := Vector3(x, s.y(top - 0.06), 0.1)
			var fork := Vector3(x + 0.04, s.y(top + 0.32), 0.14)
			s.cap(root, fork, 0.05, 0.03, BARK, 0.04, VolumeSculpt.HORNY)
			s.cap(
				fork, fork + Vector3(0.16, 0.16, 0.02), 0.03, 0.01, BARK, 0.02, VolumeSculpt.HORNY
			)
			s.cap(fork, fork + Vector3(-0.12, 0.2, 0.0), 0.03, 0.01, BARK, 0.02, VolumeSculpt.HORNY)
	if s.has("seed_pods"):
		s.use("belly")
		for i: int in 3:
			var at := Vector3(0.12 - i * 0.18, s.y(0.5), 0.36)
			s.cap(at + Vector3(0, 0.12, -0.04), at, 0.012, 0.012, BARK, 0.01)
			s.ellipsoid(at - Vector3(0, 0.06, 0), Vector3(0.05, 0.08, 0.05), POD, 0.01)
	if s.has("walking_tree"):
		s.use("back")
		s.cap(
			Vector3(-0.06, s.y(top - 0.04), 0),
			Vector3(-0.06, s.y(top + 0.5), 0),
			0.1,
			0.06,
			BARK,
			0.05,
			VolumeSculpt.HORNY
		)
		var crown: Array[Vector3] = [
			Vector3(-0.06, top + 0.72, 0.0),
			Vector3(0.24, top + 0.6, 0.06),
			Vector3(-0.36, top + 0.6, 0.06),
			Vector3(0.06, top + 0.62, 0.22),
			Vector3(-0.2, top + 0.84, 0.1)
		]
		for i: int in crown.size():
			var at := crown[i]
			s.ball(
				Vector3(at.x, s.y(at.y), at.z),
				0.2 - (i % 2) * 0.03,
				VolumeSculpt.mix(LEAF, s.dark, 0.15 * (i % 3)),
				0.06
			)


static func _add_weaver(s: VolumeSculpt, top: float) -> void:
	if s.has("glass_threads"):
		s.use("tail")
		var spinner := Vector3(-0.6, s.y(0.64), 0.12)
		s.ball(spinner, 0.11, VolumeSculpt.mix(s.skin, THREAD, 0.5), 0.04)
		var low := Vector3(-0.72, s.y(0.03), 0.2)
		s.cap(spinner, low, 0.022, 0.016, THREAD, 0.005, VolumeSculpt.HORNY)
		s.ball(low, 0.04, CRYSTAL, 0.004, VolumeSculpt.HORNY)
	if s.has("trip_lines"):
		s.use("low")
		for foot: Vector2 in FEET:
			var at := Vector3(foot.x, s.y(0.03), foot.y + 0.04)
			for side: float in [-1.0, 1.0]:
				var end := at + Vector3(side * 0.22, 0.0, 0.2)
				s.cap(at, end, 0.016, 0.016, THREAD, 0.004, VolumeSculpt.HORNY)
				s.ball(end, 0.035, CRYSTAL, 0.004, VolumeSculpt.HORNY)
	if s.has("snare_net"):
		s.use("arms")
		var corners: Array[Vector3] = [
			Vector3(0.6, s.y(0.86), 0.3),
			Vector3(0.96, s.y(0.86), 0.3),
			Vector3(0.96, s.y(0.4), 0.3),
			Vector3(0.6, s.y(0.4), 0.3)
		]
		s.triangle(corners[0], corners[1], corners[2], 0.004, THREAD, 0.01)
		s.triangle(corners[0], corners[2], corners[3], 0.004, THREAD, 0.01)
		for i: int in 3:
			var x := 0.69 + i * 0.09
			s.cap(
				Vector3(x, s.y(0.86), 0.31), Vector3(x, s.y(0.4), 0.31), 0.007, 0.007, THREAD, 0.003
			)
	if s.has("thread_wings"):
		s.use("back")
		var root := Vector3(0.04, s.y(top - 0.04), 0.14)
		var tips: Array[Vector3] = [
			Vector3(0.3, s.y(top + 0.36), 0.42),
			Vector3(-0.2, s.y(top + 0.42), 0.46),
			Vector3(-0.5, s.y(top + 0.16), 0.4)
		]
		for i: int in tips.size():
			s.cap(root, tips[i], 0.014, 0.006, THREAD, 0.01, VolumeSculpt.HORNY)
			if i > 0:
				s.triangle(root, tips[i - 1], tips[i], 0.004, THREAD, 0.01)
	if s.has("great_web"):
		s.use("back")
		# A wheel of threads standing over the back, the creature's home.
		var hub := Vector3(-0.2, s.y(top + 0.46), 0.16)
		var spokes := 7
		var inner: Array[Vector3] = []
		var outer: Array[Vector3] = []
		for i: int in spokes:
			var angle := TAU * i / spokes + 0.3
			var end := hub + Vector3(cos(angle) * 0.5, sin(angle) * 0.4, 0.0)
			inner.append(hub + (end - hub) * 0.45)
			outer.append(hub + (end - hub) * 0.85)
			s.cap(hub, end, 0.016, 0.012, THREAD, 0.003, VolumeSculpt.HORNY)
		for i: int in spokes:
			var next := (i + 1) % spokes
			s.cap(inner[i], inner[next], 0.012, 0.012, THREAD, 0.003, VolumeSculpt.HORNY)
			s.cap(outer[i], outer[next], 0.012, 0.012, THREAD, 0.003, VolumeSculpt.HORNY)
		s.ball(hub, 0.05, CRYSTAL, 0.01, VolumeSculpt.HORNY)


static func _add_compass(s: VolumeSculpt) -> void:
	s.use("")
	if s.has("iron_nose"):
		# A dark iron snout with a rust ring, no eye.
		s.ball(s.on_head(0.4, 0.0, 0.0), 0.11, IRON, 0.04, VolumeSculpt.METAL)
		s.ellipsoid(
			s.on_head(0.4, 0.0, 0.0), Vector3(0.05, 0.13, 0.13), RUST, 0.01, VolumeSculpt.HORNY
		)
	if s.has("rust_whorls"):
		_use_flank(s)
		for whorl: Vector2 in [Vector2(0.06, 0.82), Vector2(-0.26, 0.76)]:
			for i: int in 6:
				var angle := i * 1.2
				var reach := 0.02 + i * 0.022
				s.ellipsoid(
					Vector3(whorl.x + cos(angle) * reach, s.y(whorl.y + sin(angle) * reach), 0.35),
					Vector3(0.035, 0.035, 0.02),
					RUST,
					0.008,
					VolumeSculpt.HORNY
				)
		s.use("")
	if s.has("path_memory"):
		# A crest of iron plates, like the teeth of a key.
		for i: int in 4:
			s.ellipsoid(
				s.on_head(0.14 - i * 0.12, 0.3 - absf(i - 1.5) * 0.03, 0.0),
				Vector3(0.06, 0.08 - (i % 2) * 0.025, 0.02),
				IRON,
				0.02,
				VolumeSculpt.METAL
			)
	if s.has("pull_sense"):
		var base := s.on_head(0.12, 0.2, 0.08)
		var tip := base + Vector3(0.18, 0.2, 0.06)
		s.cap(base, tip, 0.02, 0.008, IRON, 0.02, VolumeSculpt.METAL)
		s.ball(tip, 0.03, RUST, 0.01)
	if s.has("field_sight"):
		s.use("back")
		for i: int in 2:
			var wide := 0.6 + i * 0.16
			var points: Array[Vector3] = [
				Vector3(0.36, s.y(0.9), 0.1 + i * 0.12),
				Vector3(0.3, s.y(1.4 + i * 0.12), 0.1 + i * 0.12),
				Vector3(0.3 - wide * 1.4, s.y(1.4 + i * 0.12), 0.1 + i * 0.12),
				Vector3(-0.62, s.y(0.9), 0.1 + i * 0.12)
			]
			s.curve(points, 0.012, 0.012, FIELD, 0.004, VolumeSculpt.GLOWING, 6)
		s.use("")


static func _add_spark(s: VolumeSculpt, top: float) -> void:
	if s.has("copper_blood"):
		_use_flank(s)
		for i: int in 3:
			var y := 0.66 + i * 0.12
			var points: Array[Vector3] = [
				Vector3(0.26, s.y(y), 0.34),
				Vector3(0.0, s.y(y + 0.06), 0.38),
				Vector3(-0.3, s.y(y - 0.04), 0.36)
			]
			s.curve(points, 0.014, 0.01, COPPER, 0.01, VolumeSculpt.METAL, 3)
	if s.has("shock_skin"):
		s.use("back")
		for i: int in 6:
			var x := 0.28 - i * 0.14
			s.ball(
				Vector3(x, s.y(top - 0.02 - (i % 2) * 0.1), 0.18 + (i % 2) * 0.1),
				0.028,
				SPARK,
				0.004,
				VolumeSculpt.GLOWING
			)
	if s.has("charge_coils"):
		s.use("back")
		for x: float in [0.14, -0.3]:
			var base := Vector3(x, s.y(top - 0.06), 0.06)
			for j: int in 3:
				s.ellipsoid(
					base + Vector3(0, 0.07 + j * 0.07, 0),
					Vector3(0.07 - j * 0.01, 0.022, 0.07 - j * 0.01),
					COPPER,
					0.008,
					VolumeSculpt.METAL
				)
			s.ball(base + Vector3(0, 0.3, 0), 0.045, SPARK, 0.01, VolumeSculpt.GLOWING)
	if s.has("arc_spines"):
		s.use("back")
		var tips: Array[Vector3] = []
		for i: int in 4:
			var x := 0.2 - i * 0.2
			var tip := Vector3(x - 0.04, s.y(top + 0.3), 0.06)
			s.cap(
				Vector3(x, s.y(top - 0.06), 0.04),
				tip,
				0.04,
				0.008,
				COPPER,
				0.02,
				VolumeSculpt.METAL
			)
			tips.append(tip)
		for i: int in tips.size() - 1:
			var mid := (tips[i] + tips[i + 1]) * 0.5 + Vector3(0, 0.06, 0)
			s.cap(tips[i], mid, 0.01, 0.01, SPARK, 0.003, VolumeSculpt.GLOWING)
			s.cap(mid, tips[i + 1], 0.01, 0.01, SPARK, 0.003, VolumeSculpt.GLOWING)
	if s.has("living_lightning"):
		s.use("back")
		var bolt: Array[Vector3] = [
			Vector3(-0.5, s.y(top + 0.02), 0.06),
			Vector3(-0.34, s.y(top + 0.34), 0.1),
			Vector3(-0.18, s.y(top + 0.2), 0.12),
			Vector3(0.0, s.y(top + 0.56), 0.14),
			Vector3(0.12, s.y(top + 0.36), 0.12),
			Vector3(0.3, s.y(top + 0.62), 0.1)
		]
		for i: int in bolt.size() - 1:
			s.cap(bolt[i], bolt[i + 1], 0.03, 0.02, SPARK, 0.01, VolumeSculpt.GLOWING)
		s.ellipsoid(
			Vector3(-0.08, s.y(0.84), 0.28),
			Vector3(0.3, 0.2, 0.08),
			SPARK,
			0.04,
			VolumeSculpt.GLOWING
		)
	s.use("")


static func _add_brew(s: VolumeSculpt, top: float) -> void:
	if s.has("yellow_gut"):
		s.use("belly")
		s.ellipsoid(
			Vector3(-0.06, s.y(0.58), 0.32),
			Vector3(0.26, 0.15, 0.07),
			SULPHUR,
			0.03,
			VolumeSculpt.HORNY
		)
		for x: float in [0.06, -0.14]:
			s.cap(
				Vector3(x, s.y(0.56), 0.38),
				Vector3(x + 0.02, s.y(0.66), 0.4),
				0.03,
				0.005,
				SULPHUR,
				0.005,
				VolumeSculpt.HORNY
			)
	if s.has("gas_bladder"):
		s.use("back")
		s.ball(Vector3(-0.2, s.y(top + 0.12), 0.0), 0.22, GAS, 0.08, VolumeSculpt.MEMBRANE)
		for i: int in 3:
			s.ball(
				Vector3(-0.56 - i * 0.08, s.y(top + 0.1 + i * 0.1), 0.06),
				0.04 + i * 0.015,
				GAS,
				0.01,
				VolumeSculpt.MEMBRANE
			)
	if s.has("boiling_belly"):
		s.use("belly")
		s.ellipsoid(
			Vector3(-0.06, s.y(0.58), 0.32),
			Vector3(0.28, 0.17, 0.07),
			VolumeSculpt.mix(s.dark, BOIL, 0.3),
			0.03
		)
		for i: int in 5:
			s.ball(
				Vector3(0.14 - i * 0.1, s.y(0.54 + (i % 2) * 0.08), 0.38),
				0.035,
				BOIL,
				0.006,
				VolumeSculpt.GLOWING
			)
	if s.has("etched_teeth"):
		s.use("")
		for i: int in 3:
			var at := s.on_head(0.24 + i * 0.06, -0.12, 0.16 - i * 0.05)
			var tip := at + Vector3(0.03, -0.2 + i * 0.03, 0.02)
			s.cap(at, tip, 0.045, 0.008, SULPHUR, 0.01, VolumeSculpt.HORNY)
	if s.has("acid_heart"):
		s.use("belly")
		var heart := Vector3(0.04, s.y(0.66), 0.36)
		s.ball(heart, 0.1, ACID, 0.03, VolumeSculpt.MEMBRANE)
		for i: int in 4:
			var angle := 0.4 + i * 1.5
			s.cap(
				heart,
				heart + Vector3(cos(angle) * 0.24, sin(angle) * 0.16, 0.0),
				0.02,
				0.006,
				ACID,
				0.01,
				VolumeSculpt.MEMBRANE
			)
	s.use("")
