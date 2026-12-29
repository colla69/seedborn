## The new creature's trunk, head, mouth and tail, from build() of Beast in
## research/evolution-sketch.html. CreatureBuild calls it after it has read the traits.
##
##   VolumeTrunk.add_trunk(sculpt)
##   VolumeTrunk.add_head(sculpt)
##   VolumeTrunk.add_tail(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumePartTails := preload("res://src/render/volume_part_tails.gd")

## The rim of little lights around a bell.
const BELL_LIGHTS := 9
## How much thicker a walker's tail is under Double Belt than under Fat Belt.
const DOUBLE_BELT_GROW := 1.5


static func add_trunk(s: VolumeSculpt) -> void:
	var centre := Vector3(0, s.centre_y, 0)
	var r := VolumeSculpt.BODY_RADIUS
	if s.is_bell:
		s.ellipsoid(centre, Vector3(r * 1.12, r * 1.05, r * 1.12), s.skin, 0.08)
		s.ellipsoid(
			Vector3(0, s.centre_y - 0.2, 0),
			Vector3(r * 1.32, 0.12, r * 1.32),
			VolumeSculpt.mix(s.skin, s.belly, 0.35),
			0.12
		)
		for i: int in BELL_LIGHTS:
			var t := (i + 0.5) / BELL_LIGHTS * PI
			s.ball(
				Vector3(cos(t) * 0.58, s.centre_y - 0.24, sin(t) * 0.58),
				0.06,
				VolumeSculpt.ACCENT,
				0.05
			)
	elif s.is_round:
		var radii := Vector3(0.42, 0.4, 0.42) if s.is_lean else Vector3(r, r * 0.93, r)
		s.ellipsoid(centre, radii, s.skin, 0.1)
	else:
		var line := trunk_line(s)
		s.cap(
			line["rear"],
			line["front"],
			line["rear_radius"],
			line["front_radius"],
			s.skin,
			0.1 if not s.stands else 0.12
		)
	if s.stands and s.rise > 1:
		s.ellipsoid(Vector3(0.05, 1.2, 0), Vector3(0.29, 0.36, 0.31), s.skin, 0.12)
	if not s.is_round and not s.stands:
		var radii := Vector3(0.44, 0.24, 0.26) if s.is_lean else Vector3(0.52, 0.33, 0.36)
		s.ellipsoid(Vector3(-0.06, s.y(0.64), 0), radii, s.skin, 0.12)


## The capsule of a walker's or a coil's trunk: its rear and front end points and their radii.
## The front end is where the eyes and the mouth sit until a Head trait grows a head.
static func trunk_line(s: VolumeSculpt) -> Dictionary:
	if s.stands and s.rise > 1:
		return _line(Vector3(-0.04, 0.98, 0), Vector3(0.02, 1.5, 0), 0.26, 0.33)
	if s.stands:
		return _line(Vector3(-0.42, 0.68, 0), Vector3(0.28, 1.08, 0), 0.29, 0.38)
	return _line(
		Vector3(-0.42, s.y(0.74), 0),
		Vector3(0.3, s.y(0.8), 0),
		0.27 if s.is_lean else 0.35,
		0.35 if s.is_lean else 0.37
	)


## Whether the creature shows a tail: one a trait grew, or the fat tail of a famine answer.
static func shows_tail(s: VolumeSculpt) -> bool:
	return s.has_tail or s.answer("famine", "body") > 0


static func _line(
	rear: Vector3, front: Vector3, rear_radius: float, front_radius: float
) -> Dictionary:
	return {"rear": rear, "front": front, "rear_radius": rear_radius, "front_radius": front_radius}


static func add_head(s: VolumeSculpt) -> void:
	if not s.has_head and not s.is_round:
		_add_face(s)
		return
	if s.stands:
		var neck := Vector3(0.02, 1.6, 0) if s.rise > 1 else Vector3(0.3, 1.15, 0)
		s.cap(neck, s.on_head(-0.06, -0.1), 0.24, 0.2, s.skin, 0.12)
	elif s.is_coil:
		_add_coil_front(s)
	elif not s.is_round:
		s.cap(Vector3(0.3, s.y(0.88), 0), s.on_head(-0.08, -0.06), 0.28, 0.23, s.skin, 0.14)
	var hs := s.head_scale
	if not s.is_round:
		s.ellipsoid(s.on_head(0, 0), Vector3(0.34, 0.31, 0.31) * hs, s.skin, 0.08)
		s.cap(s.on_head(0.14, -0.07), s.on_head(0.34, -0.11), 0.2 * hs, 0.15 * hs, s.skin, 0.1)
	_add_mouth(s)
	if not s.is_round:
		_add_nose_dot(s)


## A front without a head: a walker's eyes and mouth sit on the front end of its trunk, and a
## coil's raised front ends in a round tip that carries them.
static func _add_face(s: VolumeSculpt) -> void:
	if s.is_coil:
		_add_coil_front(s)
		s.ball(s.head, VolumeSculpt.HEAD_RADIUS * s.head_scale, s.skin, 0.1)
	_add_mouth(s)
	_add_nose_dot(s)


## The raised front of a coil, from the trunk up to where the head sits.
static func _add_coil_front(s: VolumeSculpt) -> void:
	var top := s.y(1.5 if s.long_neck else 1.2)
	s.curve(
		[
			Vector3(0.25, s.y(0.78), 0),
			Vector3(0.78, s.y(0.85), 0),
			Vector3(0.45, top, 0),
			s.on_head(-0.06, -0.08)
		],
		0.31,
		0.17,
		s.skin,
		0.12,
		VolumeSculpt.FLESH,
		7
	)


static func _add_nose_dot(s: VolumeSculpt) -> void:
	s.ball(
		_on_face(s, s.on_head(0.475, -0.045, 0.055)),
		0.018,
		VolumeSculpt.INK,
		0.004,
		VolumeSculpt.HORNY
	)


## A point of the snout, laid onto the front's surface when there is no head and so no snout.
static func _on_face(s: VolumeSculpt, point: Vector3) -> Vector3:
	if s.has_head:
		return point
	return s.head + (point - s.head).normalized() * VolumeSculpt.HEAD_RADIUS * s.head_scale


## The tail, which Fat Belt and Double Belt make fat, and none under a sting. A tail of the
## parts of the animal takes its place, drawn by VolumePartTails; a coil keeps its body.
static func add_tail(s: VolumeSculpt) -> void:
	var fat := s.answer("famine", "body")
	if VolumePartTails.draws_tail(s):
		if s.is_coil:
			_add_coil_body(s, 0)
	elif s.is_coil:
		if shows_tail(s):
			_add_coil_tail(s, fat)
		else:
			_add_coil_body(s, fat)
	elif s.has("sting_tail") or not shows_tail(s):
		pass
	elif s.stands and fat == 0:
		if s.rise < 2:
			s.curve(
				[Vector3(-0.62, 0.7, 0), Vector3(-0.74, 0.66, 0), Vector3(-0.8, 0.7, 0)],
				0.12,
				0.05,
				s.skin,
				0.1,
				VolumeSculpt.FLESH,
				3
			)
	elif not s.is_round or fat > 0:
		s.use("tail")
		_add_walker_tail(s, fat)
		s.use("")


## Where the tail ends, for what hangs from it.
## Without a tail, that is the back of the trunk, or the end of a coil's long body.
static func tail_end(s: VolumeSculpt) -> Vector3:
	if s.is_round:
		return Vector3(-0.42, s.centre_y - 0.12, 0)
	if s.is_coil:
		return Vector3(-1.62, 0.55, 0) if shows_tail(s) else VolumePartTails.COIL_TAIL_ROOT
	if not shows_tail(s):
		return trunk_back(s)
	return Vector3(-1.1, s.y(1.02), 0)


## The back of a walker's trunk: its rear end, one radius further back.
static func trunk_back(s: VolumeSculpt) -> Vector3:
	var line := trunk_line(s)
	var rear: Vector3 = line["rear"]
	return rear - Vector3(line["rear_radius"], 0, 0)


static func _add_mouth(s: VolumeSculpt) -> void:
	var hs := s.head_scale
	if s.has("big_jaws"):
		s.ellipsoid(s.on_head(0.2, -0.24), Vector3(0.34, 0.13, 0.25) * hs, s.dark, 0.05)
		for i: int in 4:
			s.cap(
				s.on_head(0.5 - i * 0.11, -0.2, 0.08 + i * 0.05),
				s.on_head(0.53 - i * 0.11, -0.07, 0.1 + i * 0.055),
				0.034,
				0.004,
				VolumeSculpt.HORN,
				0.005,
				VolumeSculpt.HORNY
			)
		for i: int in 3:
			s.cap(
				s.on_head(0.44 - i * 0.11, -0.12, 0.12 + i * 0.045),
				s.on_head(0.46 - i * 0.11, -0.25, 0.13 + i * 0.045),
				0.03,
				0.004,
				VolumeSculpt.HORN,
				0.005,
				VolumeSculpt.HORNY
			)
	elif s.is_round:
		var widen := 1.1 if s.is_bell else 1.0
		var smile: Array[Vector3] = []
		for corner: Vector3 in [
			s.on_sphere(0.3, 0.02, 1.01),
			s.on_sphere(0.85, -0.2, 1.05),
			s.on_sphere(1.4, 0.02, 1.01)
		]:
			smile.append(Vector3(corner.x * widen, corner.y, corner.z * widen))
		s.curve(smile, 0.014, 0.01, VolumeSculpt.INK, 0.004, VolumeSculpt.HORNY, 6)
	else:
		s.curve(
			[
				_on_face(s, s.on_head(0.48, -0.15, 0)),
				_on_face(s, s.on_head(0.42, -0.21, 0.13)),
				_on_face(s, s.on_head(0.16, -0.17, 0.235))
			],
			0.013,
			0.01,
			VolumeSculpt.INK,
			0.004,
			VolumeSculpt.HORNY,
			5
		)


static func _add_walker_tail(s: VolumeSculpt, fat: int) -> void:
	if fat == 0:
		s.curve(
			[
				Vector3(-0.6, s.y(0.8), 0),
				Vector3(-1, s.y(0.66), 0),
				Vector3(-1.12, s.y(1), 0),
				Vector3(-1.2, s.y(1.3), 0)
			],
			0.18,
			0.05,
			s.skin,
			0.1,
			VolumeSculpt.FLESH,
			6
		)
		return
	var grow := DOUBLE_BELT_GROW if fat > 1 else 1.0
	s.cap(
		Vector3(-0.6, s.y(0.76), 0),
		Vector3(-0.82, s.y(0.8), 0),
		0.2 * grow,
		0.23 * grow,
		s.skin,
		0.12
	)
	s.cap(
		Vector3(-0.82, s.y(0.8), 0), Vector3(-1.12, s.y(0.98), 0), 0.23 * grow, 0.07, s.skin, 0.08
	)
	if fat > 1:
		s.ellipsoid(
			Vector3(-0.72, s.y(0.74), 0),
			Vector3(0.27, 0.3, 0.3),
			VolumeSculpt.mix(s.skin, s.belly, 0.4),
			0.03
		)


static func _add_coil_tail(s: VolumeSculpt, fat: int) -> void:
	_add_coil_body(s, fat)
	if s.has("sting_tail"):
		return
	s.curve(
		[
			Vector3(-1.36, 0.2, 0),
			Vector3(-1.42, 0.05, 0),
			Vector3(-1.6, 0.12, 0),
			Vector3(-1.66, 0.62, 0)
		],
		0.15,
		0.04,
		s.skin,
		0.08,
		VolumeSculpt.FLESH,
		5
	)


## The coil's long body behind the trunk, up to where its tail begins.
static func _add_coil_body(s: VolumeSculpt, fat: int) -> void:
	s.curve(
		[
			Vector3(-0.4, s.y(0.72), 0),
			Vector3(-0.75, s.y(0.5), 0),
			Vector3(-0.72, 0.2, 0),
			Vector3(-0.95, 0.42, 0)
		],
		0.31,
		0.24,
		s.skin,
		0.14,
		VolumeSculpt.FLESH,
		5
	)
	s.curve(
		[
			Vector3(-0.95, 0.42, 0),
			Vector3(-1.12, 0.62, 0),
			Vector3(-1.32, 0.5, 0),
			Vector3(-1.36, 0.2, 0)
		],
		0.24,
		0.15,
		s.skin,
		0.1,
		VolumeSculpt.FLESH,
		5
	)
	if fat > 0:
		var grow := Vector2(1.25, 1.2) if fat > 1 else Vector2.ONE
		s.ellipsoid(
			Vector3(-1.3, 0.32, 0),
			Vector3(0.32 * grow.x, 0.27 * grow.y, 0.27),
			VolumeSculpt.mix(s.skin, s.belly, 0.3),
			0.08
		)
