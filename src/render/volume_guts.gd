## The guts of the part trees (data/part_traits.json), drawn on the belly: each one changes
## the shape or the colour of the belly so it can be told apart at first glance. The parts
## are placed on a walker's belly and the frame "belly" moves them onto the other plans.
## CreatureBuild.read() names the gut in VolumeSculpt.gut.
##
##   VolumeGuts.add_gut(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

## The guts drawn here. A look that holds several shows the one grown last.
const TRAITS: Array[String] = [
	"short_gut",
	"long_gut",
	"grinding_gut",
	"thin_gut",
	"water_belly",
	"feast_belly",
	"acid_gut",
	"poison_gut",
	"two_stomachs",
	"gas_belly",
	"furnace_gut",
	"sap_veins",
	"helper_gut",
]
## Guts that narrow the trunk, as Hunter Gut does.
const NARROWING: Array[String] = ["thin_gut"]

const LOOP := Color("e9879a")
const STONES: Array[Color] = [Color("9b958f"), Color("c2b9ab"), Color("857f7b"), Color("aaa297")]
const CLEAR := Color("d9f2ff")
const WATER := Color("4fa8e6")
const WATER_LINE := Color("e2f6ff")
const ACID := Color("b8dc2e")
const ACID_BUBBLE := Color("f4ffb0")
const POISON := Color("7a32a8")
const POISON_SPOT := Color("26102f")
const BALLOON := Color("f4eee6")
const FURNACE_SHELL := Color("2e1b19")
const FURNACE := Color("ff8a1a")
const SAP := Color("3fae3a")
const HELPERS: Array[Color] = [Color("c4ff8a"), Color("8af2ff"), Color("fff38a")]

## The radii of a walker's belly in VolumeTrunk.add_trunk(), lean or not.
const BELLY_RADII := Vector3(0.52, 0.33, 0.36)
const LEAN_RADII := Vector3(0.44, 0.24, 0.26)


static func add_gut(s: VolumeSculpt) -> void:
	if s.gut.is_empty():
		return
	s.use("belly")
	match s.gut:
		"short_gut":
			_add_short(s)
		"long_gut":
			_add_long(s)
		"grinding_gut":
			_add_grinding(s)
		"thin_gut":
			_add_thin(s)
		"water_belly":
			_add_water(s)
		"feast_belly":
			_add_feast(s)
		"acid_gut":
			_add_acid(s)
		"poison_gut":
			_add_poison(s)
		"two_stomachs":
			_add_two_stomachs(s)
		"gas_belly":
			_add_gas(s)
		"furnace_gut":
			_add_furnace(s)
		"sap_veins":
			_add_sap(s)
		"helper_gut":
			_add_helpers(s)
	s.use("")


## A flat belly plate held high, with two dark folds under it where it tucks in.
static func _add_short(s: VolumeSculpt) -> void:
	s.ellipsoid(_on(s, -0.06, 0.6, -0.03), Vector3(0.34, 0.14, 0.05), s.belly, 0.03)
	var fold := VolumeSculpt.mix(s.skin, s.dark, 0.85)
	_line(s, [Vector2(0.26, 0.47), Vector2(-0.06, 0.42), Vector2(-0.38, 0.47)], 0.026, fold)
	_line(s, [Vector2(0.18, 0.39), Vector2(-0.06, 0.35), Vector2(-0.3, 0.39)], 0.022, fold)


## A round belly hanging low, with pink loops of gut showing through.
static func _add_long(s: VolumeSculpt) -> void:
	var bulge := Bulge.new(Vector3(-0.06, 0.48, 0.1), Vector3(0.46, 0.27, 0.32))
	bulge.add_to(s, s.skin, 0.1, VolumeSculpt.FLESH)
	var loops: Array[Array] = [
		[Vector2(0.24, 0.56), Vector2(0.1, 0.64), Vector2(-0.02, 0.48), Vector2(-0.14, 0.62)],
		[Vector2(-0.14, 0.62), Vector2(-0.26, 0.5), Vector2(-0.36, 0.58)],
		[Vector2(0.2, 0.4), Vector2(0.04, 0.32), Vector2(-0.12, 0.42), Vector2(-0.3, 0.36)],
	]
	for loop: Array in loops:
		_line(s, loop, 0.034, LOOP, VolumeSculpt.MEMBRANE, 0.0, bulge)


## Lumps of skin on the belly, each with a grinding stone pressing out of it.
static func _add_grinding(s: VolumeSculpt) -> void:
	var lumps: Array[Vector2] = [
		Vector2(0.16, 0.52),
		Vector2(-0.04, 0.44),
		Vector2(-0.26, 0.5),
		Vector2(0.04, 0.62),
		Vector2(-0.18, 0.64)
	]
	for i: int in lumps.size():
		var lump := lumps[i]
		s.ball(_on(s, lump.x, lump.y, -0.04), 0.1, s.skin, 0.06)
		s.ball(
			_on(s, lump.x, lump.y, 0.05), 0.05, STONES[i % STONES.size()], 0.01, VolumeSculpt.HORNY
		)


## A narrow waist, half clear, with the thin gut showing through it.
static func _add_thin(s: VolumeSculpt) -> void:
	s.ellipsoid(
		_on(s, -0.1, 0.52, -0.02), Vector3(0.16, 0.2, 0.05), CLEAR, 0.02, VolumeSculpt.MEMBRANE
	)
	_line(
		s,
		[Vector2(-0.02, 0.68), Vector2(-0.14, 0.56), Vector2(-0.04, 0.44), Vector2(-0.16, 0.36)],
		0.02,
		LOOP,
		VolumeSculpt.FLESH,
		0.0
	)


## A clear blue belly with a light water line across it and bubbles above.
static func _add_water(s: VolumeSculpt) -> void:
	var water := Bulge.new(Vector3(-0.06, 0.48, 0.1), Vector3(0.42, 0.24, 0.3))
	water.add_to(s, WATER, 0.04, VolumeSculpt.WET)
	s.ellipsoid(_on(s, -0.06, 0.56, 0.0, water), Vector3(0.34, 0.02, 0.04), WATER_LINE, 0.01)
	for bubble: Vector3 in [Vector3(0.1, 0.62, 0.03), Vector3(-0.18, 0.64, 0.025)]:
		var at := _on(s, bubble.x, bubble.y, 0.0, water)
		s.ball(at, bubble.z, WATER_LINE, 0.005, VolumeSculpt.WET)


## A huge belly that hangs down nearly to the ground, with a fold where it hangs.
static func _add_feast(s: VolumeSculpt) -> void:
	var low := 0.32
	var hang := minf(0.32, s.y(low) - 0.04)
	var hide := VolumeSculpt.mix(s.skin, s.belly, 0.6)
	s.ellipsoid(Vector3(-0.06, s.y(low), 0.08), Vector3(0.58, hang, 0.46), hide, 0.12)
	var fold := VolumeSculpt.mix(s.skin, s.dark, 0.7)
	_line(s, [Vector2(0.3, 0.62), Vector2(-0.06, 0.66), Vector2(-0.42, 0.62)], 0.024, fold)


## A yellow-green belly with pale bubbles on it.
static func _add_acid(s: VolumeSculpt) -> void:
	s.ellipsoid(_on(s, -0.06, 0.5, -0.03), Vector3(0.34, 0.18, 0.07), ACID, 0.03, VolumeSculpt.WET)
	var bubbles: Array[Vector3] = [
		Vector3(0.12, 0.54, 0.04),
		Vector3(-0.04, 0.44, 0.032),
		Vector3(-0.2, 0.56, 0.04),
		Vector3(0.02, 0.6, 0.026),
		Vector3(-0.28, 0.46, 0.03),
		Vector3(0.18, 0.44, 0.026)
	]
	for bubble: Vector3 in bubbles:
		s.ball(_on(s, bubble.x, bubble.y, 0.03), bubble.z, ACID_BUBBLE, 0.005, VolumeSculpt.WET)


## A purple belly with dark spots.
static func _add_poison(s: VolumeSculpt) -> void:
	s.ellipsoid(_on(s, -0.06, 0.5, -0.03), Vector3(0.34, 0.18, 0.07), POISON, 0.03)
	var spots: Array[Vector3] = [
		Vector3(0.14, 0.52, 0.05),
		Vector3(-0.06, 0.46, 0.06),
		Vector3(-0.24, 0.54, 0.05),
		Vector3(0.02, 0.6, 0.04),
		Vector3(-0.16, 0.4, 0.04)
	]
	for spot: Vector3 in spots:
		s.ellipsoid(
			_on(s, spot.x, spot.y, 0.035), Vector3(spot.z, spot.z * 0.8, 0.02), POISON_SPOT, 0.005
		)


## Two round swellings under the belly, one behind the other.
static func _add_two_stomachs(s: VolumeSculpt) -> void:
	var fold := VolumeSculpt.mix(s.skin, s.dark, 0.7)
	var hide := VolumeSculpt.mix(s.skin, s.belly, 0.6)
	for x: float in [0.16, -0.3]:
		s.ball(Vector3(x, s.y(0.38), 0.16), 0.25, hide, 0.04)
	_line(s, [Vector2(-0.07, 0.6), Vector2(-0.07, 0.42), Vector2(-0.07, 0.28)], 0.026, fold)


## A tight, pale, shiny balloon of a belly.
static func _add_gas(s: VolumeSculpt) -> void:
	s.ellipsoid(
		Vector3(-0.06, s.y(0.5), 0.12), Vector3(0.4, 0.3, 0.33), BALLOON, 0.03, VolumeSculpt.WET
	)


## A dark belly with orange light coming through its cracks.
static func _add_furnace(s: VolumeSculpt) -> void:
	s.ellipsoid(_on(s, -0.06, 0.5, -0.03), Vector3(0.36, 0.2, 0.08), FURNACE_SHELL, 0.03)
	var cracks: Array[Array] = [
		[Vector2(0.22, 0.58), Vector2(0.1, 0.48), Vector2(0.0, 0.56), Vector2(-0.1, 0.44)],
		[Vector2(-0.1, 0.44), Vector2(-0.2, 0.56), Vector2(-0.34, 0.48)],
		[Vector2(0.0, 0.56), Vector2(-0.04, 0.66)],
	]
	for crack: Array in cracks:
		_line(s, crack, 0.022, FURNACE, VolumeSculpt.GLOWING, 0.04)
	s.halo_last(1.0)


## Green veins that branch from the belly up over the sides.
static func _add_sap(s: VolumeSculpt) -> void:
	var veins: Array[Array] = [
		[Vector2(-0.06, 0.42), Vector2(0.12, 0.6), Vector2(0.26, 0.78)],
		[Vector2(-0.06, 0.42), Vector2(-0.06, 0.64), Vector2(-0.1, 0.86)],
		[Vector2(-0.06, 0.42), Vector2(-0.24, 0.6), Vector2(-0.4, 0.76)],
		[Vector2(0.12, 0.6), Vector2(0.3, 0.6)],
		[Vector2(-0.06, 0.64), Vector2(0.06, 0.8)],
		[Vector2(-0.24, 0.6), Vector2(-0.4, 0.56)],
	]
	for vein: Array in veins:
		_line(s, vein, 0.024, SAP, VolumeSculpt.FLESH, 0.0)


## Many small glowing dots in the belly.
static func _add_helpers(s: VolumeSculpt) -> void:
	for i: int in 14:
		var x := 0.22 - (i % 7) * 0.08
		var y := 0.42 + floorf(i / 7.0) * 0.14 + 0.04 * ((i * 3) % 2)
		s.ball(_on(s, x, y, 0.0), 0.026, HELPERS[i % HELPERS.size()], 0.004, VolumeSculpt.GLOWING)


## A point on surface at x and height y, out by out from the skin; the surface is the side
## of a walker's belly when none is given.
static func _on(s: VolumeSculpt, x: float, y: float, out: float, surface: Bulge = null) -> Vector3:
	var on := surface if surface != null else _belly(s)
	var across := (x - on.centre.x) / on.radii.x
	var up := (y - on.centre.y) / on.radii.y
	var z := on.centre.z + on.radii.z * sqrt(maxf(0.0, 1.0 - across * across - up * up))
	return Vector3(x, s.y(y), z + out)


## The ellipsoid of a walker's belly in VolumeTrunk.add_trunk(), lean or not.
static func _belly(s: VolumeSculpt) -> Bulge:
	return Bulge.new(Vector3(-0.06, 0.64, 0), LEAN_RADII if s.is_lean else BELLY_RADII)


## A line of capsules that follows surface through points (x, height), out by out from the
## skin.
static func _line(
	s: VolumeSculpt,
	points: Array,
	radius: float,
	colour: Color,
	stuff: int = VolumeSculpt.FLESH,
	out: float = 0.0,
	surface: Bulge = null
) -> void:
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		s.cap(
			_on(s, a.x, a.y, out, surface),
			_on(s, b.x, b.y, out, surface),
			radius,
			radius,
			colour,
			0.015,
			stuff
		)


## An ellipsoid that parts sit on: its centre, with the height before the lift, and its radii.
class Bulge:
	var centre: Vector3
	var radii: Vector3

	func _init(at: Vector3, size: Vector3) -> void:
		centre = at
		radii = size

	## Adds the ellipsoid itself to s.
	func add_to(s: VolumeSculpt, colour: Color, blend: float, stuff: int) -> void:
		s.ellipsoid(Vector3(centre.x, s.y(centre.y), centre.z), radii, colour, blend, stuff)
