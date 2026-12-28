## The paths of gravity and air, which grow only on some planets (#634): Drifter and Crust
## of the Body tree, Tremor and Scent of the Senses tree, and Breath of the Metabolism tree.
## The paths of light and radiation are in volume_planet_paths.gd. Each step draws
## its own part, and step 5 closes its path: the floating body carries its young on a
## mossy island, the heavy body turns to rock, the ground-listener roots into the land,
## the nose grows a frilled stalk, and the body seals itself off from the air.
## Tremor and Scent draw no eye. Nothing here glows.
##
##   VolumeGravityAirPaths.add_paths(sculpt, top)
##   var room: Vector2 = VolumeGravityAirPaths.camera_room(sculpt)  # more zoom, higher centre
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")

const SKY_SKIN := Color("bfe3f0")
const CLOUD := Color("f4f6fa")
const MOSS := Color("6f9e52")
const MOSS_DARK := Color("4e7d3c")
const SLATE := Color("6f7480")
const STONE := Color("948d86")
const STONE_LIGHT := Color("b5ada2")
const SOLE := Color("e7a0a8")
const TONGUE := Color("d9607a")
const SCENT := Color("cdb8e6")
const FROND := Color("5fae7a")
const GLASS := Color("dfe9ee")
## How much more zoom and how much higher a centre the camera needs for a part that
## stands above the back, over the head or far over the ground.
const CAMERA_ROOM := {
	"float_bladder": Vector2(0.24, 0.12),
	"wind_sail": Vector2(0.62, 0.3),
	"cloud_body": Vector2(0.4, 0.2),
	"living_island": Vector2(0.62, 0.3),
	"weather_nose": Vector2(0.4, 0.2),
	"air_garden": Vector2(0.3, 0.14),
	"ground_map": Vector2(0.2, 0.0),
	"land_feeler": Vector2(0.36, 0.0),
	"rolling_shell": Vector2(0.06, 0.0),
	"living_rock": Vector2(0.14, 0.04),
}
## Above the back, where the float bladder and what grows from it sit.
const FLOAT_RISE := 0.3
## The island of step 5 sits on top of the cloud.
const ISLAND_RISE := 0.46
const GROUND := 0.03


static func add_paths(s: VolumeSculpt, top: float) -> void:
	_add_drifter(s, top)
	_add_crust(s, top)
	_add_tremor(s)
	_add_scent(s)
	_add_breath(s, top)
	s.use("")


## The most room any held part asks of the camera.
static func camera_room(s: VolumeSculpt) -> Vector2:
	var room := Vector2.ZERO
	for id: String in CAMERA_ROOM:
		if s.has(id):
			var asked: Vector2 = CAMERA_ROOM[id]
			room = Vector2(maxf(room.x, asked.x), maxf(room.y, asked.y))
	return room


static func _add_drifter(s: VolumeSculpt, top: float) -> void:
	var float_y := s.y(top + FLOAT_RISE)
	s.use("back")
	if s.has("float_bladder"):
		var skin := VolumeSculpt.mix(s.belly, SKY_SKIN, 0.5)
		s.cap(Vector3(-0.06, s.y(top - 0.05), 0), Vector3(-0.06, float_y, 0), 0.12, 0.1, s.skin)
		s.ellipsoid(
			Vector3(-0.06, float_y, 0), Vector3(0.42, 0.28, 0.3), skin, 0.1, VolumeSculpt.MEMBRANE
		)
		s.ball(Vector3(-0.06, float_y + 0.27, 0), 0.05, s.dark, 0.03)
	if s.has("wind_sail"):
		var sail_foot := float_y + 0.18
		s.cap(Vector3(0.0, sail_foot, 0), Vector3(-0.1, sail_foot + 0.78, 0), 0.03, 0.015, s.dark)
		s.triangle(
			Vector3(0.0, sail_foot + 0.04, 0),
			Vector3(-0.1, sail_foot + 0.76, 0),
			Vector3(-0.62, sail_foot + 0.12, 0),
			0.018,
			SKY_SKIN
		)
		s.triangle(
			Vector3(0.0, sail_foot + 0.1, 0),
			Vector3(-0.08, sail_foot + 0.62, 0),
			Vector3(0.34, sail_foot + 0.2, 0),
			0.016,
			VolumeSculpt.mix(SKY_SKIN, s.belly, 0.4)
		)
	if s.has("cloud_body"):
		for puff: Vector4 in [
			Vector4(0.3, 0.02, 0.16, 0.2),
			Vector4(0.12, 0.16, 0.22, 0.22),
			Vector4(-0.18, 0.2, 0.2, 0.24),
			Vector4(-0.42, 0.06, 0.18, 0.2),
			Vector4(-0.02, -0.08, 0.32, 0.18),
			Vector4(-0.32, -0.1, 0.3, 0.17),
		]:
			s.ball(Vector3(puff.x, float_y + puff.y, puff.z), puff.w, CLOUD, 0.14)
	if s.has("living_island"):
		_add_island(s, float_y)
	if s.has("trailing_threads"):
		s.use("low")
		var thread := VolumeSculpt.mix(s.skin, s.belly, 0.5)
		for i: int in 4:
			var x := 0.24 - i * 0.2
			var z := 0.18 + (i % 2) * 0.1
			s.curve(
				[
					Vector3(x, s.y(0.46), z),
					Vector3(x - 0.14, s.y(0.3), z + 0.04),
					Vector3(x - 0.34, s.y(0.16), z + 0.02)
				],
				0.025,
				0.012,
				thread,
				0.03
			)
			s.ball(Vector3(x - 0.34, s.y(0.16), z + 0.02), 0.035, VolumeSculpt.HORN, 0.02)


## Step 5 of Drifter: a mossy island on top of the float, with three young sitting on it
## and a small plant growing between them.
static func _add_island(s: VolumeSculpt, float_y: float) -> void:
	var ground := float_y + ISLAND_RISE
	s.dome(Vector3(-0.08, ground - 0.14, 0), Vector3(0.56, 0.16, 0.4), ground - 0.14, MOSS, 0.04)
	s.ellipsoid(Vector3(-0.08, ground - 0.16, 0), Vector3(0.5, 0.1, 0.36), MOSS_DARK, 0.06)
	s.cap(
		Vector3(-0.1, ground, 0), Vector3(-0.12, ground + 0.32, 0), 0.025, 0.015, VolumeSculpt.WOOD
	)
	s.ball(Vector3(-0.12, ground + 0.36, 0), 0.08, MOSS, 0.05)
	for young: Vector3 in [Vector3(0.18, 0, 0.12), Vector3(-0.34, 0, 0.16), Vector3(-0.1, 0, 0.24)]:
		var at := Vector3(young.x, ground + 0.06, young.z)
		s.ellipsoid(at, Vector3(0.09, 0.07, 0.07), s.skin, 0.06)
		s.ball(at + Vector3(0.09, 0.06, 0), 0.06, s.skin, 0.05)
		s.ball(at + Vector3(0.13, 0.08, 0.035), 0.014, VolumeSculpt.INK, 0.004)


static func _add_crust(s: VolumeSculpt, top: float) -> void:
	if s.has_whole_limb("low_legs"):
		var pillar := VolumeSculpt.mix(s.skin, s.dark, 0.35)
		for foot: Vector3 in _feet(s):
			s.cap(foot + Vector3(0, 0.24, 0), foot + Vector3(0, 0.02, 0), 0.15, 0.17, pillar, 0.08)
			s.ellipsoid(foot + Vector3(0.02, -0.01, 0), Vector3(0.2, 0.06, 0.17), s.dark, 0.05)
	s.use("back")
	if s.has("thick_plates"):
		var plate := VolumeSculpt.mix(SLATE, s.skin, 0.25)
		for i: int in 4:
			var x := 0.22 - i * 0.24
			s.ellipsoid(
				Vector3(x, s.y(top - 0.04 - absf(i - 1.5) * 0.04), 0),
				Vector3(0.17, 0.08, 0.32),
				plate if i % 2 == 0 else VolumeSculpt.mix(plate, s.dark, 0.3),
				0.02,
				VolumeSculpt.SHELL,
				-0.3
			)
	if s.has("rolling_shell"):
		var band := VolumeSculpt.mix(s.dark, SLATE, 0.5)
		s.use("")
		for i: int in 3:
			if s.is_round:
				var cy := s.centre_y
				s.ellipsoid(
					Vector3(-0.2 + i * 0.2, cy, 0),
					Vector3(0.05, 0.5, 0.5),
					band,
					0.02,
					VolumeSculpt.SHELL
				)
			else:
				var at := Vector3(0.14 - i * 0.26, s.y(0.78), 0)
				if s.stands:
					at = Vector3(0.1, 1.0 + i * 0.22, 0)
				s.ellipsoid(at, Vector3(0.05, 0.4, 0.4), band, 0.02, VolumeSculpt.SHELL)
	if s.has("living_rock"):
		_add_rock(s, top)
	s.use("")
	if s.has("ram_head"):
		var bone := VolumeSculpt.mix(VolumeSculpt.HORN, s.dark, 0.25)
		var size := s.head_scale
		s.ellipsoid(
			s.on_head(0.18, 0.2), Vector3(0.2, 0.14, 0.27) * size, bone, 0.06, VolumeSculpt.HORNY
		)
		s.ellipsoid(
			s.on_head(0.34, 0.12), Vector3(0.08, 0.12, 0.18) * size, bone, 0.04, VolumeSculpt.HORNY
		)


## Step 5 of Crust: the back has turned to boulders with moss on them, and the body sits
## on a slab of the same rock.
static func _add_rock(s: VolumeSculpt, top: float) -> void:
	for stone: Vector4 in [
		Vector4(0.24, 0.0, 0.1, 0.2),
		Vector4(-0.02, 0.06, 0.16, 0.24),
		Vector4(-0.3, 0.02, 0.12, 0.22),
		Vector4(-0.5, -0.08, 0.2, 0.16),
		Vector4(0.06, -0.1, 0.32, 0.15),
	]:
		var colour := STONE if stone.y > 0.0 else STONE_LIGHT
		s.ball(
			Vector3(stone.x, s.y(top + stone.y), stone.z), stone.w, colour, 0.04, VolumeSculpt.SHELL
		)
	for moss: Vector3 in [
		Vector3(-0.04, 0.28, 0.1), Vector3(-0.3, 0.22, 0.06), Vector3(0.22, 0.18, 0.08)
	]:
		s.ball(Vector3(moss.x, s.y(top + moss.y), moss.z), 0.07, MOSS, 0.05)
	s.use("")
	var centre := (
		Vector3(0, 0, 0) if s.is_round else Vector3(-0.06 if not s.is_coil else -0.5, 0, 0)
	)
	var width := 0.5 if s.is_round else (1.1 if s.is_coil else 0.7)
	s.ellipsoid(
		centre + Vector3(0, 0.08, 0), Vector3(width, 0.1, 0.44), STONE, 0.04, VolumeSculpt.SHELL
	)


static func _add_tremor(s: VolumeSculpt) -> void:
	var feet := _feet(s)
	if s.has("listening_feet"):
		for i: int in mini(feet.size(), 2):
			var foot := feet[i]
			s.ellipsoid(foot + Vector3(0.02, -0.02, 0), Vector3(0.15, 0.04, 0.13), SOLE, 0.04)
			for j: int in 6:
				var t := PI * (j + 0.5) / 6.0
				var at := Vector3(foot.x + cos(t) * 0.26, GROUND, foot.z + sin(t) * 0.1)
				s.ball(at, 0.022, VolumeSculpt.mix(s.dark, SOLE, 0.4), 0.01)
	if s.has("ground_map"):
		var centre := Vector3(0.0 if s.is_round else -0.06, GROUND, 0)
		for ring: int in 3:
			var reach := 0.5 + ring * 0.18
			for j: int in 9:
				var t := PI * j / 8.0
				var at := centre + Vector3(cos(t) * reach, 0, sin(t) * reach * 0.6)
				s.ball(
					at,
					0.026 - ring * 0.004,
					VolumeSculpt.mix(s.dark, VolumeSculpt.ACCENT, 0.5),
					0.01
				)
	s.use("belly")
	if s.has("drum_belly"):
		var at := Vector3(-0.06, s.y(0.56), 0.36)
		s.ellipsoid(
			at,
			Vector3(0.24, 0.17, 0.05),
			VolumeSculpt.mix(s.belly, VolumeSculpt.HORN, 0.5),
			0.03,
			VolumeSculpt.MEMBRANE
		)
		for j: int in 8:
			var t := TAU * j / 8.0
			s.ball(at + Vector3(cos(t) * 0.24, sin(t) * 0.17, 0.0), 0.03, s.dark, 0.02)
	s.use("low")
	if s.has("step_reader"):
		for i: int in 6:
			var x := 0.3 - i * 0.14
			var z := 0.2 + (i % 2) * 0.08
			s.cap(
				Vector3(x, s.y(0.42), z),
				Vector3(x + 0.04, GROUND, z + 0.08),
				0.018,
				0.008,
				s.dark,
				0.01
			)
	if s.has("land_feeler"):
		var root := VolumeSculpt.mix(s.dark, VolumeSculpt.WOOD, 0.4)
		for i: int in 4:
			var x := 0.2 - i * 0.2
			var out := 0.5 + i * 0.12
			var reach := Vector3(x + (0.55 if i < 2 else -0.55), GROUND, 0.3 + out * 0.4)
			s.curve(
				[Vector3(x, s.y(0.44), 0.2), Vector3(x, GROUND + 0.06, 0.3), reach],
				0.04,
				0.012,
				root,
				0.04
			)
			s.ball(reach, 0.04, VolumeSculpt.HORN, 0.02)
	s.use("")


static func _add_scent(s: VolumeSculpt) -> void:
	if s.has("wide_nostrils"):
		var flare := VolumeSculpt.mix(s.skin, s.dark, 0.3)
		s.ellipsoid(
			s.on_head(0.36, 0.02, 0.08), Vector3(0.08, 0.07, 0.07) * s.head_scale, flare, 0.04
		)
		s.ball(s.on_head(0.42, 0.02, 0.09), 0.03 * s.head_scale, VolumeSculpt.INK, 0.01)
	if s.has("forked_tongue"):
		var tip := s.on_head(0.52, -0.2)
		s.cap(s.on_head(0.3, -0.12), tip, 0.03, 0.022, TONGUE, 0.03)
		s.cap(tip, s.on_head(0.64, -0.16, 0.07), 0.02, 0.008, TONGUE, 0.02)
	if s.has("weather_nose"):
		var stalk := VolumeSculpt.mix(s.skin, s.belly, 0.4)
		var crown := s.on_head(0.36, 0.86)
		s.curve([s.on_head(0.34, 0.04), s.on_head(0.56, 0.4), crown], 0.07, 0.04, stalk, 0.06)
		for lobe: Vector3 in [
			Vector3(0.1, 0.08, 0.0), Vector3(-0.06, 0.06, 0.1), Vector3(0.02, 0.16, 0.06)
		]:
			s.ellipsoid(
				crown + lobe * s.head_scale,
				Vector3(0.11, 0.05, 0.08) * s.head_scale,
				VolumeSculpt.mix(SKY_SKIN, s.belly, 0.3),
				0.03,
				VolumeSculpt.MEMBRANE
			)
	s.use("tail")
	if s.has("scent_trail"):
		s.ellipsoid(
			Vector3(-0.48, s.y(0.84), 0.26), Vector3(0.09, 0.07, 0.06), VolumeSculpt.ACCENT, 0.04
		)
		for i: int in 4:
			var at := Vector3(-0.72 - i * 0.18, s.y(0.6 - i * 0.08), 0.18 + i * 0.03)
			s.ball(at, 0.07 - i * 0.012, SCENT, 0.03, VolumeSculpt.MEMBRANE)
	s.use("back")
	if s.has("scent_mask"):
		var fringe := VolumeSculpt.mix(s.skin, s.dark, 0.4)
		for i: int in 7:
			var x := 0.32 - i * 0.13
			var z := 0.3 + (i % 2) * 0.03
			s.cap(
				Vector3(x, s.y(1.02), z),
				Vector3(x - 0.04, s.y(0.5), z + 0.06),
				0.05,
				0.025,
				fringe,
				0.04
			)
	s.use("")


## Breath is Metabolism, so only its highest step shows in full, and each step on its own
## must be clear.
static func _add_breath(s: VolumeSculpt, top: float) -> void:
	var chest := _chest(s)
	var size := 0.8 if s.is_round or s.stands else 1.0
	if s.has("big_lungs"):
		s.ellipsoid(chest, Vector3(0.36, 0.4, 0.4) * size, s.skin, 0.16)
		for i: int in 3:
			var at := chest + Vector3(-0.12 + i * 0.12, 0, 0) * size
			s.ellipsoid(
				at, Vector3(0.026, 0.41, 0.42) * size, VolumeSculpt.mix(s.skin, s.dark, 0.7), 0.02
			)
	if s.has("air_sacs"):
		var sac := VolumeSculpt.mix(SKY_SKIN, s.belly, 0.3)
		s.ball(s.on_head(-0.05, -0.36, 0.12), 0.16 * s.head_scale, sac, 0.06, VolumeSculpt.MEMBRANE)
		s.ball(
			chest + Vector3(-0.22, 0.04, 0.3) * size, 0.15 * size, sac, 0.06, VolumeSculpt.MEMBRANE
		)
		s.ball(
			chest + Vector3(-0.48, -0.02, 0.28) * size,
			0.13 * size,
			sac,
			0.06,
			VolumeSculpt.MEMBRANE
		)
	if s.has("breathing_skin"):
		var flap := VolumeSculpt.mix(s.skin, SOLE, 0.5)
		for i: int in 4:
			for j: int in 3:
				var at := chest + Vector3(-0.12 - i * 0.16, 0.14 - j * 0.14, 0.34) * size
				s.triangle(
					at,
					at + Vector3(-0.1, 0.03, 0.04) * size,
					at + Vector3(-0.06, -0.06, 0.05) * size,
					0.01,
					flap
				)
	if s.has("air_garden"):
		s.use("back")
		for i: int in 5:
			var x := 0.28 - i * 0.18
			var tip := Vector3(x - 0.08, s.y(top + 0.42 - absf(i - 2) * 0.08), 0.06 * (i % 2))
			s.curve(
				[Vector3(x, s.y(top - 0.04), 0), Vector3(x + 0.04, s.y(top + 0.2), 0), tip],
				0.03,
				0.012,
				FROND,
				0.03
			)
			s.ball(
				tip + Vector3(0, 0.06, 0),
				0.05,
				VolumeSculpt.mix(SKY_SKIN, VolumeSculpt.WHITE, 0.4),
				0.02,
				VolumeSculpt.MEMBRANE
			)
		s.use("")
	if s.has("breathless"):
		var glass := VolumeSculpt.mix(s.skin, GLASS, 0.6)
		s.ellipsoid(chest, Vector3(0.4, 0.43, 0.43) * size, glass, 0.06, VolumeSculpt.SHELL)
		for i: int in 2:
			var at := chest + Vector3(-0.1 + i * 0.2, 0, 0) * size
			s.ellipsoid(at, Vector3(0.02, 0.44, 0.44) * size, s.dark, 0.01, VolumeSculpt.SHELL)
		s.ellipsoid(
			s.on_head(0.4 if s.is_round else 0.32, -0.1),
			Vector3(0.08, 0.1, 0.16) * s.head_scale,
			VolumeSculpt.mix(GLASS, s.dark, 0.3),
			0.03,
			VolumeSculpt.SHELL
		)


## Where the feet stand on each plan, from VolumeLimbs.
static func _feet(s: VolumeSculpt) -> Array[Vector3]:
	var feet: Array[Vector3] = []
	if s.is_round:
		for t: float in VolumeLimbs.ROUND_LEGS:
			var out := Vector3(cos(t), 0, sin(t))
			feet.append(
				out * 0.55 + Vector3(0, 0.3, 0) if s.is_bell else out * 1.02 + Vector3(0, 0.08, 0)
			)
	elif s.is_coil:
		var xs: Array = VolumeLimbs.RISEN_COIL_LEGS if s.rise > 0 else VolumeLimbs.COIL_LEGS
		for x: float in xs:
			feet.append(Vector3(x + 0.05, 0.07, 0.37))
	elif s.stands:
		if s.rise > 1:
			feet.append(Vector3(0.08, 0.06, 0.21))
		else:
			feet.append(Vector3(-0.33, 0.06, 0.29))
			feet.append(Vector3(0.66, 0.09, 0.42))
	else:
		for leg: Vector2 in VolumeLimbs.WALKER_LEGS:
			feet.append(Vector3(leg.y, 0.09, 0.27))
	return feet


## The middle of the chest on each plan, where Breath swells the body.
static func _chest(s: VolumeSculpt) -> Vector3:
	if s.is_round:
		return Vector3(0.12, s.centre_y - 0.1, 0.26)
	if s.stands:
		return Vector3(0.14, 1.45, 0) if s.rise > 1 else Vector3(0.4, 1.05, 0)
	if s.is_coil:
		return Vector3(0.3, s.y(0.75), 0)
	return Vector3(0.2, s.y(0.8), 0)
