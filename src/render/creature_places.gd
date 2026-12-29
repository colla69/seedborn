## Where each part of a creature lies in its picture, found from the primitives that draw it
## and the camera of creature_volume.gdshader. A place is a Rect2 in shares of the usual
## square picture: (0, 0) is its top left, (1, 1) its bottom right, and a place may reach
## outside 0..1.
##
##   var creature := CreatureBuild.build(look, paint)
##   var head: Rect2 = creature["places"]["head"]
##   var eyes := CreaturePlaces.of_trait(before, creature, "eyes")
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const VolumeTrunk := preload("res://src/render/volume_trunk.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")
const VolumeLimbEnds := preload("res://src/render/volume_limb_ends.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")

## The camera of the shader: the way it looks, how far back it stands, and how much it
## spreads the zoom.
const VIEW := Vector3(0.62, 0.2, 1.0)
const DISTANCE := 7.0
const SPREAD := 1.35
## The rows each part of data/part_traits.json lies in. ALL is every row, LIMBS the end of
## the part's own name.
const ALL := "all"
const LIMBS := "limbs"
const TRUNK := "trunk"
const HEAD := "head"
const TAIL := "tail"
const ANIMAL := "animal"
const ROWS_OF_PART := {
	ANIMAL: ALL,
	"skin": ALL,
	"energy": ALL,
	"front": LIMBS,
	"back": LIMBS,
	"head": HEAD,
	"eyes": HEAD,
	"ears": HEAD,
	"nose": HEAD,
	"feelers": HEAD,
	"voice": HEAD,
	"food": HEAD,
	"breath": TRUNK,
	"gut": TRUNK,
	"tail": TAIL,
}
## How far around the hips and feet the place of a bare end reaches, about a leg's thickness.
const BARE_END_RADIUS := 0.12
## The half side of the place of a tail that draws nothing, around where the tail ends.
const BARE_TAIL_HALF_SIDE := 0.35
## When more of the primitives before a trait than this share are gone, the trait moved the
## whole body, such as Upright Walk.
const MOVED_BODY_SHARE := 0.5


## Where point lands on the picture of an unturned creature seen by camera (x, y, zoom), in
## shares of the square picture.
static func project(point: Vector3, camera: Vector3) -> Vector2:
	var q := point - Vector3(camera.x, camera.y, 0.0)
	var view := VIEW.normalized()
	var across := Vector3.UP.cross(view).normalized()
	var up := view.cross(across)
	var u := Vector2(q.dot(across), q.dot(up)) * _lens(q, camera)
	return Vector2(0.5 + u.x, 0.5 - u.y)


## The bounds of the projected rows, each point grown by its row's largest radius, on both
## sides, since the shader mirrors z. The scenery, such as the trees of Giant Body, is left out.
static func box_of(rows: Array, camera: Vector3) -> Rect2:
	var boxes: Array[Rect2] = []
	var scenery := _scenery_colours()
	for row: Array in rows:
		if Vector3(row[16], row[17], row[18]) in scenery:
			continue
		var radius := _largest_radius(row)
		for point: Vector3 in _points_of(row):
			boxes.append_array(_ball_boxes(point, radius, camera))
	return _bounds(boxes)


## The bounds of balls of radius around points, on both sides.
static func box_around(points: Array[Vector3], radius: float, camera: Vector3) -> Rect2:
	var boxes: Array[Rect2] = []
	for point: Vector3 in points:
		boxes.append_array(_ball_boxes(point, radius, camera))
	return _bounds(boxes)


## Where a trait shows on part: the box of what wearing draws that without does not. Both are
## creatures of CreatureBuild.build(). The part's own place when the trait draws nothing new,
## such as a skin that only colours, or when it moved the whole body. The whole animal when
## neither has a size, such as Giant Body on a star.
static func of_trait(without: Dictionary, wearing: Dictionary, part: String) -> Rect2:
	var before: Array = without["primitives"]
	var after: Array = wearing["primitives"]
	var added := _missing_from(after, before)
	var gone := _missing_from(before, after)
	var place := Rect2()
	if not added.is_empty() and gone.size() <= before.size() * MOVED_BODY_SHARE:
		place = box_of(added, wearing["camera"])
	if not place.has_area():
		place = wearing["places"][part]
	return place if place.has_area() else wearing["places"][ANIMAL]


## The place of every part of data/part_traits.json and of the whole animal, for the sculpt
## once _raise() and _stretch() moved its rows by height and length, seen by camera.
static func of_sculpt(s: VolumeSculpt, camera: Vector3, height: float, length: float) -> Dictionary:
	var places := {}
	var all := box_of(s.rows, camera)
	for part: String in ROWS_OF_PART:
		match ROWS_OF_PART[part]:
			ALL:
				places[part] = all
			LIMBS:
				places[part] = _limb_place(s, part, camera, height, length)
			TAIL:
				places[part] = _tail_place(s, camera, height, length)
			HEAD:
				places[part] = _head_place(s, camera, height, length)
			var group:
				places[part] = box_of(s.part_rows.get(group, []), camera)
	return places


## The same place for every part, such as for the drop.
static func everywhere(rows: Array, camera: Vector3) -> Dictionary:
	var all := box_of(rows, camera)
	var places := {}
	for part: String in ROWS_OF_PART:
		places[part] = all
	return places


static func _limb_place(
	s: VolumeSculpt, place: String, camera: Vector3, height: float, length: float
) -> Rect2:
	var rows: Array = s.limb_rows.get(place, [])
	if not rows.is_empty():
		return box_of(rows, camera)
	var points: Array[Vector3] = []
	for socket: Dictionary in VolumeLimbEnds.sockets(s, place):
		points.append(_moved(socket["hip"], height, length))
		points.append(_moved(socket["foot"], height, length))
	return box_around(points, BARE_END_RADIUS, camera)


static func _tail_place(s: VolumeSculpt, camera: Vector3, height: float, length: float) -> Rect2:
	var rows: Array = s.part_rows.get(TAIL, [])
	if not rows.is_empty():
		return box_of(rows, camera)
	var end := _moved(VolumeTrunk.tail_end(s), height, length)
	return box_around([end] as Array[Vector3], BARE_TAIL_HALF_SIDE, camera)


## Without a head, the head is the front that carries the face: the front end of a walker's
## trunk, which draws only a mouth there, or the round tip of a coil's raised front.
static func _head_place(s: VolumeSculpt, camera: Vector3, height: float, length: float) -> Rect2:
	if s.has_head or s.is_round:
		return box_of(s.part_rows.get(HEAD, []), camera)
	var front := _moved(s.head, height, length)
	var half_side := VolumeSculpt.HEAD_RADIUS * s.head_scale
	return box_around([front] as Array[Vector3], half_side, camera)


## A point of the sculpt moved as _raise() and _stretch() move the rows.
static func _moved(point: Vector3, height: float, length: float) -> Vector3:
	return Vector3(point.x * length, point.y + height, point.z)


## How much the shader's camera scales a length at q, measured from the camera's target.
static func _lens(q: Vector3, camera: Vector3) -> float:
	return DISTANCE / (DISTANCE - q.dot(VIEW.normalized())) / (camera.z * SPREAD)


## The square around a ball at point and at its mirror in z.
static func _ball_boxes(point: Vector3, radius: float, camera: Vector3) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for at: Vector3 in [point, Vector3(point.x, point.y, -point.z)]:
		var grow := radius * _lens(at - Vector3(camera.x, camera.y, 0.0), camera)
		boxes.append(Rect2(project(at, camera), Vector2.ZERO).grow(grow))
	return boxes


static func _bounds(boxes: Array[Rect2]) -> Rect2:
	if boxes.is_empty():
		return Rect2()
	var out := boxes[0]
	for box: Rect2 in boxes:
		out = out.merge(box)
	return out


## The rows of rows that among does not hold.
static func _missing_from(rows: Array, among: Array) -> Array:
	var known := {}
	for row: Array in among:
		known[row] = true
	return rows.filter(func(row: Array) -> bool: return not known.has(row))


## The points of a row in the layout of VolumeSculpt.add(): an ellipsoid and a dome keep
## their radii in the second point, and a dome its cut height in the third.
static func _points_of(row: Array) -> Array[Vector3]:
	var shape: int = row[0]
	var points: Array[Vector3] = [Vector3(row[4], row[5], row[6])]
	if shape == VolumeSculpt.CAPSULE or shape == VolumeSculpt.TRIANGLE:
		points.append(Vector3(row[8], row[9], row[10]))
	if shape == VolumeSculpt.TRIANGLE:
		points.append(Vector3(row[12], row[13], row[14]))
	return points


static func _largest_radius(row: Array) -> float:
	var shape: int = row[0]
	if shape == VolumeSculpt.ELLIPSOID or shape == VolumeSculpt.DOME:
		return maxf(float(row[8]), maxf(float(row[9]), float(row[10])))
	if shape == VolumeSculpt.CAPSULE:
		return maxf(float(row[3]), float(row[7]))
	return float(row[3])


## The colours of the scenery, such as the trees of Giant Body, which is no part of the animal.
static func _scenery_colours() -> Array[Vector3]:
	return [
		CreatureVolume.linear(VolumeLimbs.TREE_TRUNK), CreatureVolume.linear(VolumeLimbs.TREE_TOP)
	]
