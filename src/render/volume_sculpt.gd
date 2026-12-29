## The kit the new creature is built with: the list of primitives as
## creature_volume.gdshader reads them, the colours, and what the traits say about the body.
## A port of the helpers inside build() of Beast in research/evolution-sketch.html. Each
## part file under src/render/volume_*.gd adds its primitives through it.
##
##   var sculpt := VolumeSculpt.new()
##   sculpt.cap(Vector3(0, 0.5, 0), Vector3(0.4, 0.6, 0), 0.3, 0.2, sculpt.skin)
##   var rows: Array = sculpt.rows
extends RefCounted

const CreatureVolume := preload("res://src/render/creature_volume.gd")

## The primitive types of the shader.
const CAPSULE := 0
const ELLIPSOID := 1
const TRIANGLE := 2
const DOME := 3

## The materials of the shader: how a primitive is lit.
const FLESH := 0
const HORNY := 1
const WET := 2
const GLOWING := 3
const MEMBRANE := 4
const SHELL := 5
const METAL := 6

## The sketch's part colours, the same on every planet.
const ACCENT := Color("f0784f")
const HORN := Color("f6ead0")
const INK := Color("241d2b")
const WOOD := Color("7a5533")
const LIGHT_DOTS := Color("fff0a0")
const WHITE := Color("ffffff")

## The sketch mixes colours in linear light with this power.
const GAMMA := 2.2
## A ball is a capsule this short.
const BALL_LENGTH := 0.0001
const BODY_RADIUS := 0.47
## The radius of a walker's head when head_scale is 1.
const HEAD_RADIUS := 0.34
const FEATURES := 16
## How many points highest_on() looks at along a curve.
const HIGHEST_SAMPLES := 32
## The place in a row that holds the halo's strength: the alpha of the colour texel.
const ROW_HALO := 19

var rows: Array = []
var features := PackedFloat32Array()
var skin: Color
var belly: Color
var dark: Color

## The plan and what the held traits make of it.
var plan := "walker"
var is_round := false
var is_coil := false
var is_bell := false
var is_star := false
## How far the hands path has risen: 1 Knuckle Walk, 2 Upright Walk, 3 Tool Hands. With
## limbs_apart, Knuckle Walk in front gives 1, Upright Walk behind 2, and Tool Hands on top 3.
var rise := 0
var stands := false
var has_fins := false
var is_lean := false
var is_giant := false
var long_neck := false
var eight_legs := false
## Whether a held trait grew the head or the tail. Until then a walker has neither, and
## its eyes and mouth sit on the front of the trunk. Always true for a look without part traits.
var has_head := true
var has_tail := true
## Whether the look names its limbs: then only front and back draw limbs, each at its end,
## and "" leaves that end bare.
var limbs_apart := false
var front := ""
var back := ""
## The rows each end of the limbs drew, by "front" and "back", once limbs_apart drew them,
## and by "once" the parts of the old limbs that are not a limb, such as a keel.
var limb_rows: Dictionary = {}
## The rows the trunk, the head and the tail drew, by "trunk", "head" and "tail".
var part_rows: Dictionary = {}
## The height of the trunk's centre, and how far the body sits above or below a walker's.
var centre_y := 0.0
var lift := 0.0
var head := Vector3.ZERO
var head_scale := 1.0
## How big the seed made the eyes.
var eye_scale := 1.0
## The traits that show in full, and the answers as danger/tree to level.
var held: Dictionary = {}
var answers: Dictionary = {}
## Whether the look is one of the part trees, and the gut and the energy of the part trees
## that show in full, "" for none.
var of_parts := false
var gut := ""
var energy := ""
## The last held skin that colours the whole skin, such as a coat or Mirror Hide.
var last_skin := ""
## The frames by name: a group of parts drawn elsewhere on the body, moved and scaled.
var frames: Dictionary = {}

var _frame: Dictionary = {}


func _init() -> void:
	features.resize(FEATURES)


func has(trait_id: String) -> bool:
	return held.has(trait_id)


## Whether a limb trait held is drawn over the whole body as the old trees drew it: not once
## limbs_apart draws it at its end.
func has_whole_limb(trait_id: String) -> bool:
	return has(trait_id) and not limbs_apart


## The level held of the answer to danger on tree_id, 0 when none.
func answer(danger: String, tree_id: String) -> int:
	return answers.get(danger + "/" + tree_id, 0)


## A height measured on a walker that stands on its legs.
func y(height: float) -> float:
	return height + lift


## Draws what follows in the frame of that name; "" draws where the parts stand.
func use(frame_name: String) -> void:
	_frame = frames.get(frame_name, {})


func frame(from: Vector3, to: Vector3, scale: float) -> Dictionary:
	return {"from": from, "to": to, "scale": scale}


func set_frame(value: Dictionary) -> void:
	_frame = value


func current_frame() -> Dictionary:
	return _frame


## A point on the head, measured from its centre.
func on_head(x: float, up: float, z: float = 0.0) -> Vector3:
	var across := head_scale * (0.86 if is_round else 1.0)
	return Vector3(head.x + x * across, head.y + up * head_scale, z * head_scale)


## A point on the round trunk of a star or a bell, by its angle around and its height.
func on_sphere(around: float, height: float, reach: float = 1.0) -> Vector3:
	var radius := BODY_RADIUS * reach
	return Vector3(
		cos(around) * cos(height) * radius,
		centre_y + sin(height) * radius * (1.05 if is_bell else 0.93),
		sin(around) * cos(height) * radius
	)


## Adds one primitive in the row layout of CreatureVolume.data_image(), moved by the frame.
func add(
	shape: int,
	points: Array[Vector3],
	radii: Vector2,
	colour: Color,
	blend: float,
	stuff: int,
	turn: Vector2 = Vector2.ZERO
) -> void:
	var a := points[0]
	var b := points[1]
	var c := points[2]
	if not _frame.is_empty():
		var from: Vector3 = _frame["from"]
		var to: Vector3 = _frame["to"]
		var scale: float = _frame["scale"]
		a = to + scale * (a - from)
		b = to + scale * (b - from) if shape == CAPSULE or shape == TRIANGLE else b * scale
		if shape == TRIANGLE:
			c = to + scale * (c - from)
		elif shape == DOME:
			c = Vector3(to.y + scale * (c.x - from.y), 0.0, 0.0)
		radii *= scale
		blend *= scale
	var light := CreatureVolume.linear(colour)
	rows.append(
		[
			shape,
			blend,
			stuff,
			radii.x,
			a.x,
			a.y,
			a.z,
			radii.y,
			b.x,
			b.y,
			b.z,
			turn.x,
			c.x,
			c.y,
			c.z,
			turn.y,
			light.x,
			light.y,
			light.z,
			0.0
		]
	)


func cap(
	a: Vector3,
	b: Vector3,
	start_radius: float,
	end_radius: float,
	colour: Color,
	blend: float = 0.08,
	stuff: int = FLESH
) -> void:
	add(CAPSULE, [a, b, Vector3.ZERO], Vector2(start_radius, end_radius), colour, blend, stuff)


func ball(
	at: Vector3, radius: float, colour: Color, blend: float = 0.06, stuff: int = FLESH
) -> void:
	cap(at, at + Vector3(0, BALL_LENGTH, 0), radius, radius, colour, blend, stuff)


func ellipsoid(
	at: Vector3,
	radii: Vector3,
	colour: Color,
	blend: float = 0.06,
	stuff: int = FLESH,
	turn_z: float = 0.0,
	turn_y: float = 0.0
) -> void:
	var turn := Vector2(turn_z, turn_y)
	add(ELLIPSOID, [at, radii, Vector3.ZERO], Vector2.ZERO, colour, blend, stuff, turn)


func triangle(
	a: Vector3,
	b: Vector3,
	c: Vector3,
	thickness: float,
	colour: Color = ACCENT,
	blend: float = 0.03,
	stuff: int = MEMBRANE
) -> void:
	add(TRIANGLE, [a, b, c], Vector2(thickness, 0), colour, blend, stuff)


## Gives the last primitive a soft glow of its colour in the air around it, for light, fire
## and lightning. The shader draws it once with the picture.
func halo_last(strength: float = 1.0) -> void:
	rows.back()[ROW_HALO] = strength


## An ellipsoid cut off below the height cut_y, such as a shell.
func dome(at: Vector3, radii: Vector3, cut_y: float, colour: Color, blend: float = 0.02) -> void:
	add(DOME, [at, radii, Vector3(cut_y, 0, 0)], Vector2.ZERO, colour, blend, FLESH)


## A Bézier curve through three or four control points, drawn as pieces capsules whose
## radius runs from start_radius to end_radius.
func curve(
	points: Array[Vector3],
	start_radius: float,
	end_radius: float,
	colour: Color,
	blend: float = 0.05,
	stuff: int = FLESH,
	pieces: int = 5
) -> void:
	for i: int in pieces:
		var from := float(i) / pieces
		var to := float(i + 1) / pieces
		cap(
			bezier(points, from),
			bezier(points, to),
			lerpf(start_radius, end_radius, from),
			lerpf(start_radius, end_radius, to),
			colour,
			blend,
			stuff
		)


## A mix of two colours in the sketch's linear light.
static func mix(from: Color, to: Color, amount: float) -> Color:
	var mixed := Color()
	for channel: int in 3:
		var value := lerpf(pow(from[channel], GAMMA), pow(to[channel], GAMMA), amount)
		mixed[channel] = pow(value, 1.0 / GAMMA)
	return mixed


## The highest point of the Bézier curve through points, such as the knee of a leg.
static func highest_on(points: Array[Vector3]) -> Vector3:
	var top := points[0]
	for i: int in range(1, HIGHEST_SAMPLES + 1):
		var at := bezier(points, float(i) / HIGHEST_SAMPLES)
		if at.y > top.y:
			top = at
	return top


## A point on the Bézier curve through any number of control points, by de Casteljau.
static func bezier(points: Array[Vector3], t: float) -> Vector3:
	var level: Array[Vector3] = points.duplicate()
	while level.size() > 1:
		for i: int in level.size() - 1:
			level[i] = level[i].lerp(level[i + 1], t)
		level.resize(level.size() - 1)
	return level[0]
