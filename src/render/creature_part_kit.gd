## The shapes and tones the Body part drawers share: limbs, hooks, teeth, strips of skin,
## and the tones of a near or a far part.
extends RefCounted

## The tones of claws, hooks and teeth, the sketch's "claw".
const CLAW: Array[Color] = [Color("fff6df"), Color("e9d9b8"), Color("a58c6c")]
## Where a toe fan points: down and forward.
const TOE_ANGLE := 0.42
const LINE_ALPHA := 0.6


## The knots of a limb from spot along its direction, length long: bent at joints knees
## that alternate their side by bend, thinner toward the foot.
static func limb_knots(
	spot: Dictionary, length: float, radius: float, joints: int, bend: float
) -> Array[Vector3]:
	var root: Vector2 = spot["at"]
	var foot := root + Vector2.from_angle(spot["dir"]) * length
	var across := (foot - root).normalized().orthogonal()
	var knots: Array[Vector3] = [Vector3(root.x, root.y, radius * 1.3)]
	for j: int in joints:
		var t := (j + 1.0) / (joints + 1.0)
		var knee := root.lerp(foot, t) + across * bend * (1.0 if j % 2 == 0 else -1.0)
		knots.append(Vector3(knee.x, knee.y, radius * lerpf(1.0, 0.62, t)))
	knots.append(Vector3(foot.x, foot.y, radius * 0.6))
	return knots


## The knots of a tail from spot, length long, swinging out by sway, from a root of
## root_size to a tip of tip_size times the spot's size.
static func curl(
	spot: Dictionary, length: float, sway: float, turn: float, root_size: float, tip_size: float
) -> Array[Vector3]:
	var root: Vector2 = spot["at"]
	var size: float = spot["size"]
	var along := Vector2.from_angle(spot["dir"])
	var knots: Array[Vector3] = []
	for k: int in 5:
		var t := k / 4.0
		var point := root + along * length * t - along.orthogonal() * sin(t * PI * turn) * sway
		knots.append(Vector3(point.x, point.y, size * lerpf(root_size, tip_size, t)))
	return knots


## A fan of toes on the ground ahead of the foot.
static func add_toes(
	painter: RefCounted,
	shapes: RefCounted,
	foot: Vector2,
	root: Vector2,
	size: float,
	rays: int,
	tones: Array
) -> void:
	var angle := TOE_ANGLE if ahead(root, foot) > 0 else PI - TOE_ANGLE
	var toes: Dictionary = painter.fan(
		foot + Vector2(0, -size * 0.6), angle, 0.95, size * 2.6, rays, 0.12
	)
	paint(painter, shapes, toes["outline"], tones)


## The sketch's claw, a hook on the ground at base, scale times its size, facing side.
static func hook(base: Vector2, scale: float, side: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in [
		Vector2(-3.5, -9),
		Vector2(1, -10),
		Vector2(7, -9),
		Vector2(11, -5),
		Vector2(13, 3),
		Vector2(8, 0),
		Vector2(4, -1),
		Vector2(-3.5, -1)
	]:
		points.append(base + Vector2(point.x * side, point.y) * scale)
	return points


## A tooth at local in frame, pointing up (-1) or down (1).
static func add_tooth(
	shapes: RefCounted, frame: Transform2D, local: Vector2, pointing: float, height: float
) -> void:
	var tooth := (
		frame
		* PackedVector2Array(
			[
				local + Vector2(-0.05, 0),
				local + Vector2(0, height * pointing),
				local + Vector2(0.05, 0)
			]
		)
	)
	shapes.add_polygon(tooth, PackedColorArray([CLAW[1], CLAW[0], CLAW[1]]))


## The hanging strip between the spots, from left to right, depth times their size deep,
## its lower edge scalloped by scallop.
static func strip(
	painter: RefCounted, spots: Array[Dictionary], depth: float, scallop: float
) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for spot: Dictionary in spots:
		outline.append(spot["at"])
	for i: int in range(spots.size() - 1, 0, -1):
		var low := below(spots[i], depth)
		var next := below(spots[i - 1], depth)
		var dip := low.lerp(next, 0.5) + Vector2(0, float(spots[i]["size"]) * scallop)
		var edge: PackedVector2Array = painter.curve(low, dip, next)
		outline.append_array(edge.slice(0, -1))
	outline.append(below(spots[0], depth))
	return outline


## count lines from top to bottom across the strip, evenly spaced.
static func folds(
	shapes: RefCounted,
	spots: Array[Dictionary],
	depth: float,
	count: int,
	color: Color,
	width: float
) -> void:
	var first: Vector2 = spots[0]["at"]
	var last: Vector2 = spots[-1]["at"]
	for i: int in count:
		var t := (i + 1.0) / (count + 1.0)
		var top := first.lerp(last, t)
		var size := lerpf(spots[0]["size"], spots[-1]["size"], t)
		shapes.add_stroke(
			PackedVector2Array([top, top + Vector2(0, size * depth * 0.95)]), color, width
		)


static func below(spot: Dictionary, depth: float) -> Vector2:
	return spot["at"] + Vector2(0, float(spot["size"]) * depth)


## Points on a grid around the skin spot, every step apart, every other row shifted.
static func grid(spot: Dictionary, step: float) -> PackedVector2Array:
	var centre: Vector2 = spot["at"]
	var size: float = spot["size"]
	var cells := PackedVector2Array()
	var row_height := step * 0.7
	var rows := ceili(size * 1.6 / row_height)
	var columns := ceili(size * 2.8 / step)
	for row: int in rows + 1:
		for column: int in columns + 1:
			var shift := step / 2.0 if row % 2 == 1 else 0.0
			cells.append(
				(
					centre
					+ Vector2(-size * 1.4 + column * step + shift, -size * 0.8 + row * row_height)
				)
			)
	return cells


static func add_rays(shapes: RefCounted, rays: Array, color: Color, reach: float) -> void:
	for ray: PackedVector2Array in rays:
		shapes.add_stroke(PackedVector2Array([ray[0], ray[0].lerp(ray[1], reach)]), color, 1.6)


static func knobs(shapes: RefCounted, knots: Array[Vector3], radius: float, color: Color) -> void:
	for i: int in range(1, knots.size() - 1):
		var knob := Vector2(knots[i].x, knots[i].y)
		shapes.add_disc(knob, radius, color, Color(color, 0.4))


static func oval(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in 24:
		var angle := TAU * i / 24.0
		ring.append(centre + Vector2(cos(angle) * rx, sin(angle) * ry))
	return ring


static func paint(
	painter: RefCounted,
	shapes: RefCounted,
	outline: PackedVector2Array,
	tones: Array,
	marks: int = 0
) -> void:
	var box := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		box = box.expand(point)
	painter.paint_part(shapes, outline, tones, box, marks)


static func frame_of(spot: Dictionary) -> Transform2D:
	var size: float = spot["size"]
	return Transform2D(float(spot["dir"]), Vector2(size, size), 0.0, spot["at"])


static func layer(spot: Dictionary, behind: RefCounted, front: RefCounted) -> RefCounted:
	return behind if spot["far"] else front


## The spot with the largest size, the last at a tie.
static func largest(spots: Array) -> Dictionary:
	var best: Dictionary = spots[0]
	for spot: Dictionary in spots:
		if spot["size"] >= best["size"]:
			best = spot
	return best


static func by_x(spots: Array) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = []
	sorted.assign(spots)
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].x < b["at"].x)
	return sorted


## 1 when foot lies ahead of root to the right, -1 when to the left.
static func ahead(root: Vector2, foot: Vector2) -> float:
	return -1.0 if foot.x < root.x - 1.0 else 1.0


static func start(knots: Array[Vector3]) -> Vector2:
	return Vector2(knots[0].x, knots[0].y)


static func end(knots: Array[Vector3]) -> Vector2:
	return Vector2(knots[-1].x, knots[-1].y)


## points mirrored up and down across the line at y.
static func mirrored(points: PackedVector2Array, y: float) -> PackedVector2Array:
	var flipped := PackedVector2Array()
	for point: Vector2 in points:
		flipped.append(Vector2(point.x, 2.0 * y - point.y))
	return flipped


static func moved(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, offset) * points


static func flat_colors(count: int, color: Color) -> PackedColorArray:
	var colors := PackedColorArray()
	for i: int in count:
		colors.append(color)
	return colors


static func skin_tones(palette: Dictionary, far: bool) -> Array:
	if far:
		return [palette["base"], palette["dark"], palette["dark"]]
	return [palette["light"], palette["base"], palette["dark"]]


static func shell_tones(palette: Dictionary, far: bool) -> Array:
	var shell: Array = palette["shell"]
	if far:
		return [shell[1], shell[2], shell[2]]
	return [shell[0], shell[1], shell[2]]


static func fin_tones(palette: Dictionary, far: bool) -> Array:
	var fin: Array = palette["fin"]
	if far:
		return [fin[1], fin[1], (fin[1] as Color).darkened(0.2)]
	return [fin[0], fin[0], fin[1]]


static func claw_tones(far: bool) -> Array:
	if far:
		return [CLAW[1], CLAW[2], CLAW[2]]
	return [CLAW[0], CLAW[1], CLAW[2]]
