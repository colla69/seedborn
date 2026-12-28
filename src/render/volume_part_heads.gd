## The head and the breath of the parts of the animal: Long Neck, Neck Frill and Gills.
## Long Neck moves the head before anything is drawn (see stretched_head()); a star or a
## bell lifts its middle on a stalk instead, through VolumeSculpt.long_neck.
##
##   sculpt.head = VolumePartHeads.stretched_head(sculpt)
##   VolumePartHeads.add_parts(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const LONG_NECK := "long_neck"
const NECK_FRILL := "neck_frill"
const GILLS := "gills"
## How much longer Long Neck makes the neck of a walker.
const NECK_GROWTH := 2.0
const FRILL_RIB := Color("5a2c3c")
const FRILL_PIECES := 8
const FRILL_REACH := 0.36
const GILL_EDGE := Color("d8343a")
const GILL_SLIT := Color("2a1016")
const GILL_PLACES: Array[float] = [0.42, 0.6, 0.78]
## Where the gills of a star or a bell sit around the trunk, behind the mouth.
const ROUND_GILLS: Array[float] = [1.75, 2.0, 2.25]


## Where the head of a walker sits when it holds Long Neck: twice as far from the trunk.
static func stretched_head(s: VolumeSculpt) -> Vector3:
	if not s.has(LONG_NECK) or s.is_round or s.is_coil:
		return s.head
	var base := neck_base(s)
	return base + (s.head - base) * NECK_GROWTH


## Where a walker's or a coil's neck leaves the trunk.
static func neck_base(s: VolumeSculpt) -> Vector3:
	if s.stands:
		return Vector3(0.02, 1.6, 0) if s.rise > 1 else Vector3(0.3, 1.15, 0)
	if s.is_coil:
		return Vector3(0.45, s.y(1.5 if s.long_neck else 1.2), 0)
	return Vector3(0.3, s.y(0.88), 0)


static func add_parts(s: VolumeSculpt) -> void:
	if s.is_round:
		if s.has(NECK_FRILL):
			_add_round_frill(s)
		if s.has(GILLS):
			_add_round_gills(s)
		return
	var from := neck_base(s)
	var to := s.on_head(-0.06, -0.08)
	if s.has(NECK_FRILL):
		_add_neck_frill(s, from, to)
	if s.has(GILLS):
		_add_neck_gills(s, from, to)


## A collar that stands around the neck just behind the head: ribs with skin between them.
static func _add_neck_frill(s: VolumeSculpt, from: Vector3, to: Vector3) -> void:
	var along := (to - from).normalized()
	var up := Vector3(-along.y, along.x, 0)
	var centre := from.lerp(to, 0.72)
	var spread := FRILL_REACH * s.head_scale + 0.22
	var outer: Array[Vector3] = []
	for i: int in FRILL_PIECES + 1:
		var a := PI * i / FRILL_PIECES
		var out := up * cos(a) + Vector3(0, 0, sin(a))
		outer.append(centre + out * spread * (1.0 if i % 2 == 0 else 0.9) - along * 0.06)
	_add_frill(s, centre, outer)


## A collar around the middle of a star or a bell, below the mouth, its edge raised.
static func _add_round_frill(s: VolumeSculpt) -> void:
	var reach := VolumeSculpt.BODY_RADIUS * (1.12 if s.is_bell else 1.0) + FRILL_REACH
	var centre := Vector3(0, s.centre_y - 0.14, 0)
	var outer: Array[Vector3] = []
	for i: int in FRILL_PIECES + 1:
		var a := PI * i / FRILL_PIECES
		var edge := reach * (1.0 if i % 2 == 0 else 0.92)
		outer.append(centre + Vector3(cos(a) * edge, 0.12, sin(a) * edge))
	_add_frill(s, centre, outer)


static func _add_frill(s: VolumeSculpt, centre: Vector3, outer: Array[Vector3]) -> void:
	var web := VolumeSculpt.mix(s.skin, VolumeSculpt.ACCENT, 0.65)
	for i: int in outer.size():
		s.cap(centre.lerp(outer[i], 0.45), outer[i], 0.035, 0.022, FRILL_RIB, 0.02)
		if i > 0:
			s.triangle(centre, outer[i - 1], outer[i], 0.018, web, 0.03)


## Three slits on the side of the neck, each a dark cut in a red rim, upright across it.
static func _add_neck_gills(s: VolumeSculpt, from: Vector3, to: Vector3) -> void:
	var along := (to - from).normalized()
	var across := Vector3(-along.y, along.x, 0) * 0.1
	var side := 0.27 * s.head_scale
	for place: float in GILL_PLACES:
		var at := from.lerp(to, place) + Vector3(0, 0, side)
		_add_gill(s, at - across, at + across, Vector3(0, 0, 0.03))


static func _add_round_gills(s: VolumeSculpt) -> void:
	var reach := 1.12 if s.is_bell else 1.0
	for around: float in ROUND_GILLS:
		var low := s.on_sphere(around, -0.3, reach)
		var high := s.on_sphere(around, 0.1, reach)
		_add_gill(s, low, high, (low + high - Vector3(0, s.centre_y * 2, 0)).normalized() * 0.03)


static func _add_gill(s: VolumeSculpt, a: Vector3, b: Vector3, out: Vector3) -> void:
	s.cap(a, b, 0.05, 0.05, GILL_EDGE, 0.015)
	s.cap(a + out, b + out, 0.026, 0.026, GILL_SLIT, 0.005, VolumeSculpt.HORNY)
