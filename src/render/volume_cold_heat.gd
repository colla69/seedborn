## The paths of cold and heat from "The paths of the planets" in research/concept.md:
## Slider (Body), Swarm and Heat sight (Senses), Frost and Ember (Metabolism). Parts on the
## back and the belly are measured on a walker and drawn through the sculpt's frames, so they
## sit in the same place on a coil, a star and a bell; parts on the face go through on_head().
## Fire and light glow softly through halo_last().
##
##   VolumeColdHeat.add_parts(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const KEEL := Color("e4ecf0")
const KEEL_EDGE := Color("9fb4c4")
const HOOK := Color("3c4656")
const PADDLE := Color("d9e6ee")
const ICE := Color("bfe6ff")
const ICE_DEEP := Color("6fb7ea")
const ICE_SHELL := Color("d6f0ff")
const FROST_PALE := Color("e8f6ff")
const VEIN := Color("4f86c6")
const BREATH := Color("f2fbff")
const HUM := Color("f3a6b8")
const RUFF := Color("f4ead6")
const ALARM: Array[Color] = [Color("ff8a2a"), Color("2b2233")]
const FEELER := Color("6cc4b4")
const MIND_BEAD := Color("8ee0d0")
const PIT := Color("4a1018")
const WARM_RIM := Color("e0705a")
const HEAT_IRIS := Color("ff3a24")
const TRACK_IRIS := Color("e0b04a")
const GOGGLE := Color("3b2b26")
const SLIT := Color("ff9a2a")
const STONE: Array[Color] = [Color("8d8781"), Color("b3aba0"), Color("6e6863")]
const STONE_CORE := Color("231c18")
const CRUST := Color("2e1a17")
const COAL := Color("ff7a1f")
const VENT := Color("4a3a36")
const SMOKE := Color("8a8480")
const ASH: Array[Color] = [Color("9a9692"), Color("b8b3ad"), Color("7f7a76")]
const GLAND := Color("ff8f2a")
const SPARK := Color("ffe46a")
const FLAME: Array[Color] = [Color("fff2a0"), Color("ffc23a"), Color("ff7a1f"), Color("e8401c")]

## Where the hooks hang along each runner of the belly slide.
const HOOK_XS: Array[float] = [0.34, 0.08, -0.18, -0.44]
const ALARM_FLAGS := 3
const RUFF_TUFTS := 7
const MIND_BEADS := 7
const CRYSTALS: Array[Vector3] = [
	Vector3(0.3, 1.1, 0.12),
	Vector3(0.02, 1.18, 0.16),
	Vector3(-0.26, 1.17, 0.14),
	Vector3(-0.52, 1.06, 0.12),
	Vector3(-0.12, 1.0, 0.33)
]
const ASH_PATCHES: Array[Vector3] = [
	Vector3(0.28, 1.08, 0.16),
	Vector3(0.0, 1.14, 0.2),
	Vector3(-0.28, 1.12, 0.18),
	Vector3(-0.52, 1.0, 0.16),
	Vector3(0.16, 0.86, 0.36),
	Vector3(-0.16, 0.88, 0.38),
	Vector3(-0.42, 0.82, 0.34)
]
const VENT_XS: Array[float] = [0.18, -0.12, -0.42]
const FLAME_PIECES := 6


static func add_parts(s: VolumeSculpt) -> void:
	_add_slider(s)
	_add_swarm(s)
	_add_heat_sight(s)
	_add_frost(s)
	_add_ember(s)
	s.use("")


## Belly Slide's pale keel under the belly, in the frame in use.
static func add_keel(s: VolumeSculpt) -> void:
	s.ellipsoid(
		Vector3(-0.08, s.y(0.5), 0), Vector3(0.62, 0.12, 0.36), KEEL, 0.05, VolumeSculpt.HORNY
	)


static func _add_slider(s: VolumeSculpt) -> void:
	s.use("belly")
	if s.has_whole_limb("belly_slide"):
		add_keel(s)
		s.curve(
			[
				Vector3(-0.66, s.y(0.42), 0.4),
				Vector3(0.3, s.y(0.38), 0.42),
				Vector3(0.6, s.y(0.4), 0.4),
				Vector3(0.62, s.y(0.6), 0.36)
			],
			0.05,
			0.04,
			KEEL_EDGE,
			0.03,
			VolumeSculpt.HORNY,
			6
		)
	if s.has_whole_limb("ice_hooks"):
		for x: float in HOOK_XS:
			s.curve(
				[
					Vector3(x, s.y(0.42), 0.43),
					Vector3(x + 0.06, s.y(0.24), 0.48),
					Vector3(x + 0.16, s.y(0.28), 0.47)
				],
				0.04,
				0.008,
				HOOK,
				0.01,
				VolumeSculpt.METAL,
				4
			)
	s.use("arms")
	if s.has_whole_limb("snow_paddles"):
		for x: float in [0.3, -0.4]:
			s.ellipsoid(
				Vector3(x, s.y(0.6), 0.44),
				Vector3(0.24, 0.05, 0.16),
				PADDLE,
				0.04,
				VolumeSculpt.HORNY,
				-0.25,
				0.3
			)
	s.use("")
	if s.has("long_tusks"):
		s.curve(
			[
				s.on_head(0.3, -0.16, 0.12),
				s.on_head(0.5, -0.46, 0.18),
				s.on_head(0.78, -0.36, 0.14)
			],
			0.055,
			0.012,
			VolumeSculpt.HORN,
			0.01,
			VolumeSculpt.HORNY,
			5
		)
	if s.has("ice_breaker"):
		s.triangle(
			s.on_head(-0.1, 0.42, 0),
			s.on_head(0.62, 0.04, 0),
			s.on_head(0.2, -0.04, 0),
			0.06,
			ICE_DEEP,
			0.02,
			VolumeSculpt.HORNY
		)
		s.use("back")
		for x: float in [0.25, -0.05, -0.35]:
			s.triangle(
				Vector3(x + 0.13, s.y(1.08), 0),
				Vector3(x - 0.13, s.y(1.08), 0),
				Vector3(x + 0.08, s.y(1.36), 0),
				0.03,
				ICE_DEEP,
				0.02,
				VolumeSculpt.HORNY
			)
		s.use("")


static func _add_swarm(s: VolumeSculpt) -> void:
	if s.has("soft_hum"):
		s.ellipsoid(
			s.on_head(0.02, -0.32, 0),
			Vector3(0.12, 0.1, 0.16) * s.head_scale,
			HUM,
			0.03,
			VolumeSculpt.MEMBRANE
		)
	if s.has("huddle_call"):
		for i: int in RUFF_TUFTS:
			var a := PI * i / (RUFF_TUFTS - 1)
			var at := s.on_head(-0.32, 0.3 * cos(a), 0.34 * sin(a))
			if s.is_round:
				at = s.on_sphere(a, 0.9, 1.02)
			s.ball(at, 0.1, RUFF, 0.08)
	if s.has("shared_alarm"):
		for i: int in ALARM_FLAGS:
			var x := -0.12 + i * 0.12
			s.triangle(
				s.on_head(x - 0.08, 0.24, 0),
				s.on_head(x + 0.08, 0.24, 0),
				s.on_head(x - 0.1, 0.62 - i * 0.08, 0),
				0.02,
				ALARM[i % ALARM.size()],
				0.02
			)
	if s.has("joined_feelers"):
		var tip := s.on_head(-0.36, 0.72, 0.44)
		s.curve(
			[s.on_head(0.04, 0.26, 0.12), s.on_head(0.0, 0.62, 0.3), tip],
			0.03,
			0.02,
			FEELER,
			0.02,
			VolumeSculpt.FLESH,
			5
		)
		for finger: Vector3 in [
			Vector3(-0.12, 0.06, 0), Vector3(-0.08, 0.12, 0.06), Vector3(-0.1, 0, 0.1)
		]:
			s.cap(tip, tip + finger * s.head_scale, 0.02, 0.012, FEELER, 0.01)
	if s.has("one_mind"):
		var previous := Vector3.ZERO
		for i: int in MIND_BEADS:
			var a := -1.2 + 2.4 * i / (MIND_BEADS - 1)
			var bead := s.on_head(0.42 * sin(a), 0.58 + 0.22 * cos(a), 0.2)
			s.ball(bead, 0.045, MIND_BEAD, 0.01, VolumeSculpt.MEMBRANE)
			if i > 0:
				s.cap(previous, bead, 0.012, 0.012, MIND_BEAD, 0.005)
			previous = bead


static func _add_heat_sight(s: VolumeSculpt) -> void:
	if s.has("warm_spots"):
		for i: int in 3:
			var at := s.on_head(0.3 + i * 0.09, -0.04 - i * 0.02, 0.22 - i * 0.04)
			s.ball(at, 0.05, WARM_RIM, 0.02)
			s.ball(at + Vector3(0.01, 0, 0.02), 0.03, PIT, 0.005)
	if s.has("heat_eyes"):
		# On the middle line, so the shader's mirror does not make it a pair.
		var eye := s.on_head(0.2, 0.36, 0)
		s.ball(eye, 0.08, VolumeSculpt.mix(s.skin, s.dark, 0.5), 0.02)
		s.ball(eye + Vector3(0.04, 0.02, 0), 0.065, HEAT_IRIS, 0.004, VolumeSculpt.WET)
		s.ellipsoid(
			eye + Vector3(0.1, 0.02, 0),
			Vector3(0.01, 0.045, 0.02),
			VolumeSculpt.INK,
			0.002,
			VolumeSculpt.WET
		)
	if s.has("track_sight"):
		for z: float in [0.1, 0.18]:
			var low := s.on_head(0.44, -0.16, z)
			s.ball(low, 0.045, TRACK_IRIS, 0.004, VolumeSculpt.WET)
			s.ball(
				low + Vector3(0.02, -0.02, 0.01), 0.02, VolumeSculpt.INK, 0.002, VolumeSculpt.WET
			)
	if s.has("ember_sight"):
		var shade := s.on_head(0.26, 0.14, 0.2)
		s.ellipsoid(
			shade, Vector3(0.13, 0.07, 0.08) * s.head_scale, GOGGLE, 0.02, VolumeSculpt.HORNY
		)
		s.ellipsoid(
			shade + Vector3(0.04, 0, 0.05),
			Vector3(0.09, 0.012, 0.03) * s.head_scale,
			SLIT,
			0.004,
			VolumeSculpt.GLOWING
		)
		s.ball(shade + Vector3(0.04, 0, 0.06), 0.02, SLIT, 0.002, VolumeSculpt.GLOWING)
		s.halo_last()
	if s.has("stone_sight"):
		var centre := s.on_head(0.36, 0.3, 0)
		for i: int in STONE.size():
			s.ball(
				centre + Vector3(0.03 * i, 0.01 * i, 0),
				0.12 - 0.03 * i,
				STONE[i],
				0.01,
				VolumeSculpt.HORNY
			)
		s.ball(centre + Vector3(0.1, 0.03, 0), 0.04, STONE_CORE, 0.003, VolumeSculpt.WET)
		for around: float in [-0.9, 0.9]:
			s.ellipsoid(
				s.on_head(0.1, 0.34 + 0.06 * absf(around), 0.2),
				Vector3(0.1, 0.06, 0.08) * s.head_scale,
				STONE[2],
				0.02,
				VolumeSculpt.HORNY,
				around * 0.4
			)


static func _add_frost(s: VolumeSculpt) -> void:
	s.use("belly")
	if s.has("slow_blood"):
		s.ellipsoid(Vector3(-0.06, s.y(0.58), 0.3), Vector3(0.34, 0.2, 0.1), FROST_PALE, 0.04)
		for i: int in 4:
			var x := 0.16 - i * 0.14
			s.curve(
				[
					Vector3(x, s.y(0.72), 0.36),
					Vector3(x - 0.06, s.y(0.6), 0.39),
					Vector3(x + 0.02, s.y(0.48), 0.36)
				],
				0.014,
				0.01,
				VEIN,
				0.004,
				VolumeSculpt.FLESH,
				3
			)
	if s.has("ice_heart"):
		var heart := Vector3(0.12, s.y(0.66), 0.32)
		s.ball(heart + Vector3(-0.05, 0.05, 0), 0.08, ICE_DEEP, 0.01, VolumeSculpt.METAL)
		s.ball(heart + Vector3(0.05, 0.05, 0), 0.08, ICE_DEEP, 0.01, VolumeSculpt.METAL)
		s.triangle(
			heart + Vector3(-0.12, 0.04, 0.02),
			heart + Vector3(0.12, 0.04, 0.02),
			heart + Vector3(0, -0.14, 0.02),
			0.04,
			ICE_DEEP,
			0.01,
			VolumeSculpt.METAL
		)
		s.ball(
			heart + Vector3(0.02, 0.07, 0.07), 0.025, VolumeSculpt.WHITE, 0.002, VolumeSculpt.METAL
		)
	s.use("back")
	if s.has("frost_crystals"):
		for c: Vector3 in CRYSTALS:
			for k: int in 3:
				var lean := Vector3((k - 1) * 0.08, 0.2 + 0.06 * (k % 2), 0.04 * k)
				s.cap(
					Vector3(c.x, s.y(c.y), c.z),
					Vector3(c.x + lean.x, s.y(c.y + lean.y), c.z + lean.z),
					0.04,
					0.008,
					ICE,
					0.01,
					VolumeSculpt.METAL
				)
	if s.has("frozen_sleep"):
		s.add(
			VolumeSculpt.DOME,
			[Vector3(-0.08, s.y(0.84), 0), Vector3(0.7, 0.54, 0.54), Vector3(s.y(0.78), 0, 0)],
			Vector2.ZERO,
			ICE_SHELL,
			0.02,
			VolumeSculpt.METAL
		)
		for x: float in [0.4, 0.15, -0.1, -0.35, -0.6]:
			s.cap(
				Vector3(x, s.y(0.8), 0.46),
				Vector3(x, s.y(0.6), 0.48),
				0.035,
				0.006,
				ICE,
				0.008,
				VolumeSculpt.METAL
			)
	s.use("")
	if s.has("cold_breath"):
		s.ellipsoid(
			s.on_head(0.36, -0.12, 0.08), Vector3(0.14, 0.09, 0.12) * s.head_scale, FROST_PALE, 0.04
		)
		for i: int in 5:
			s.ball(
				s.on_head(0.5 + i * 0.1, -0.16 - i * 0.02, 0.03 * i),
				0.04 + 0.016 * i,
				BREATH,
				0.03,
				VolumeSculpt.MEMBRANE
			)


static func _add_ember(s: VolumeSculpt) -> void:
	s.use("belly")
	if s.has("warm_belly"):
		var coal := Vector3(-0.06, s.y(0.57), 0.34)
		s.ellipsoid(Vector3(-0.06, s.y(0.58), 0.3), Vector3(0.3, 0.18, 0.08), CRUST, 0.03)
		s.ball(coal, 0.09, COAL, 0.01, VolumeSculpt.GLOWING)
		s.halo_last()
		for crack: Vector3 in [
			Vector3(0.2, 0.08, 0), Vector3(-0.22, 0.06, 0), Vector3(0.02, -0.14, 0)
		]:
			s.cap(coal, coal + crack, 0.016, 0.006, COAL, 0.004, VolumeSculpt.GLOWING)
	s.use("back")
	if s.has("smoke_vents"):
		for x: float in VENT_XS:
			var mouth := Vector3(x - 0.04, s.y(1.3), 0.13)
			s.cap(Vector3(x, s.y(1.04), 0.12), mouth, 0.065, 0.05, VENT, 0.03, VolumeSculpt.HORNY)
			s.ball(mouth + Vector3(0, 0.02, 0), 0.03, COAL, 0.004, VolumeSculpt.GLOWING)
			s.halo_last()
			s.ball(mouth + Vector3(-0.06, 0.14, 0), 0.06, SMOKE, 0.04)
			s.ball(mouth + Vector3(-0.14, 0.24, 0.02), 0.045, SMOKE, 0.04)
	if s.has("ash_coat"):
		for i: int in ASH_PATCHES.size():
			var c := ASH_PATCHES[i]
			s.ellipsoid(
				Vector3(c.x, s.y(c.y), c.z),
				Vector3(0.15, 0.08, 0.1),
				ASH[i % ASH.size()],
				0.03,
				VolumeSculpt.FLESH,
				0.3 * (i % 2)
			)
	s.use("")
	if s.has("fire_glands"):
		var gland := s.on_head(0.16, -0.12, 0.26)
		s.ellipsoid(
			gland, Vector3(0.11, 0.09, 0.07) * s.head_scale, GLAND, 0.03, VolumeSculpt.GLOWING
		)
		s.halo_last()
		for spark: Vector3 in [
			Vector3(0.58, -0.08, 0.04), Vector3(0.68, -0.2, 0.1), Vector3(0.6, -0.3, 0)
		]:
			s.ball(s.on_head(spark.x, spark.y, spark.z), 0.022, SPARK, 0.002, VolumeSculpt.GLOWING)
			s.halo_last()
	if s.has("fire_breath"):
		s.ball(s.on_head(0.3, -0.16, 0), 0.1 * s.head_scale, FLAME[2], 0.04, VolumeSculpt.GLOWING)
		for i: int in FLAME_PIECES:
			var t := float(i) / (FLAME_PIECES - 1)
			s.ball(
				s.on_head(0.48 + t * 0.4, -0.14 + t * 0.06, 0.02 * i),
				0.05 + 0.06 * t,
				FLAME[mini(int(t * FLAME.size()), FLAME.size() - 1)],
				0.05,
				VolumeSculpt.GLOWING
			)
			s.halo_last()
