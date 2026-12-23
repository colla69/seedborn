## Draws a CreatureForm in the Painted style of research/creature-sketch.html: soft light
## from the top left, brush marks and no outlines. The shapes are the sketch's, in its space
## 330 wide with the ground at y 250, stretched by the form's proportions: the length
## around the middle, the thickness up from the ground.
##
##   var picture := CreaturePainter.paint(form)
##   picture.body.draw_on(canvas_item)
extends RefCounted

const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const CreatureShapes := preload("res://src/render/creature_shapes.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const BodyParts := preload("res://src/render/creature_body_parts.gd")
const SenseParts := preload("res://src/render/creature_sense_parts.gd")
const MetabolismParts := preload("res://src/render/creature_metabolism_parts.gd")
const FusionParts := preload("res://src/render/creature_fusion_parts.gd")

const WIDTH := 330.0
const CENTRE_X := 165.0
const GROUND_Y := 250.0
## The places a plan gives to the parts.
## "pairs" holds the pairs of limbs at the front that a second limb part takes, two spots
## for each pair.
const PLACES: Array[String] = [
	"legs", "pairs", "back", "tail", "flanks", "head", "eyes", "belly", "skin"
]
## The plan that floats over water; the others stand on land.
const FLOATING_PLAN := "bell"
## How far a part's tones lean toward the skin, so the creature looks like one animal.
const PART_MIX := 0.35

## The light comes from the top left.
const LIGHT_FROM := Vector2(-0.6, -0.8)
const RIM_LIGHT := Color("fffbe8")
const RIM_LIGHT_WIDTH := 5.0
const RIM_DARK_WIDTH := 9.0
const RIM_ALPHA := 0.5
## Where the middle tone of a part's gradient sits, from its top to its bottom.
const GRADIENT_MIDDLE := 0.45
## The steps of a sampled curve.
const CURVE_STEPS := 6
const MARK_SEED := 77
const MOUTH_WIDTH := 2.6
## A limb reaches the ground along its direction, but never at less than this slope, and
## never longer than this many times its size; under a plan that floats it trails shorter.
const LIMB_MIN_SLOPE := 0.35
const LIMB_MAX_REACH := 12.0
const LIMB_TRAIL := 0.75
const WINGS := "wings"
const FUSION := "fusion"

## The trunk of each bare plan, the sketch's PLANS without their parts. "spine" is a tube
## of [x, y, radius]; "dome" is [x, y, rx, ry]. "range" is the top and bottom of the
## gradient, "box" the area of the brush marks, "mouth" [x, y, width], "core" the faint
## glow of the drop in the chest [x, y, radius], "shade" the width of the shadow.
## A place holds [x, y, size, direction, 1 when it is on the far side]. A plan with
## "wing_lift" [from x, to x, height] lifts its front half off the ground when it grows
## wings.
const PLANS := {
	"walker":
	{
		"spine":
		[
			[34, 214, 2.5],
			[62, 206, 8],
			[100, 188, 19],
			[146, 174, 34],
			[196, 170, 36],
			[236, 160, 25],
			[264, 148, 24],
			[284, 151, 15]
		],
		"range": [100, 245],
		"box": [30, 105, 270, 140],
		"marks": 120,
		"mouth": [272, 163, 16],
		"core": [190, 172, 20],
		"shade": 96,
		"places":
		{
			"legs":
			[
				[112, 184, 12, PI / 2, 0],
				[220, 184, 12, PI / 2, 0],
				[136, 184, 10, PI / 2, 1],
				[234, 180, 10, PI / 2, 1]
			],
			"pairs":
			[
				[250, 172, 9, 1.3, 0],
				[258, 166, 8, 1.3, 1],
				[178, 190, 9, PI / 2, 0],
				[190, 186, 8, PI / 2, 1],
				[262, 158, 7, 0.9, 0],
				[270, 154, 6, 0.9, 1]
			],
			"back": [[166, 143, 46, -PI / 2, 0]],
			"tail": [[34, 214, 8, PI, 0]],
			"flanks":
			[
				[121, 181, 8, 0, 0],
				[143, 180, 9.5, 0, 0],
				[167, 180, 10, 0, 0],
				[191, 178, 9.5, 0, 0],
				[213, 172, 8, 0, 0]
			],
			"head": [[266, 148, 24, -0.3, 0]],
			"eyes": [[266, 140, 12, 0, 0]],
			"belly": [[166, 200, 40, PI / 2, 0]],
			"skin": [[166, 175, 90, 0, 0]],
		},
	},
	"coil":
	{
		"spine":
		[
			[12, 232, 3],
			[46, 236, 11],
			[88, 226, 18],
			[130, 216, 21],
			[172, 218, 22],
			[208, 214, 22],
			[234, 184, 20],
			[238, 148, 18],
			[252, 118, 21],
			[278, 110, 18],
			[296, 115, 11]
		],
		"range": [110, 250],
		"box": [5, 90, 300, 160],
		"marks": 130,
		"mouth": [281, 122, 13],
		"core": [172, 218, 14],
		"shade": 110,
		"wing_lift": [120, 250, 44],
		"places":
		{
			"legs":
			[
				[52, 226, 6, PI / 2, 0],
				[76, 226, 6, PI / 2, 0],
				[100, 226, 6, PI / 2, 0],
				[124, 226, 6, PI / 2, 0],
				[148, 226, 6, PI / 2, 0],
				[172, 226, 6, PI / 2, 0],
				[196, 226, 6, PI / 2, 0],
				[218, 226, 6, PI / 2, 0],
				[64, 226, 6, PI / 2, 1],
				[88, 226, 6, PI / 2, 1],
				[112, 226, 6, PI / 2, 1],
				[136, 226, 6, PI / 2, 1],
				[160, 226, 6, PI / 2, 1],
				[184, 226, 6, PI / 2, 1],
				[208, 226, 6, PI / 2, 1],
				[230, 226, 6, PI / 2, 1]
			],
			"pairs":
			[
				[236, 180, 6, 1.1, 0],
				[242, 176, 6, 1.1, 1],
				[240, 156, 5, 0.8, 0],
				[246, 152, 5, 0.8, 1],
				[250, 130, 5, 0.6, 0],
				[256, 126, 5, 0.6, 1]
			],
			"back":
			[
				[58, 224, 15, -PI / 2, 0],
				[86, 212, 18, -PI / 2, 0],
				[118, 201, 20, -PI / 2, 0],
				[152, 199, 21, -PI / 2, 0],
				[187, 198, 21, -PI / 2, 0]
			],
			"tail": [[12, 232, 3, PI, 0]],
			"flanks":
			[
				[66, 232, 4, 0, 0],
				[92, 229, 5, 0, 0],
				[120, 223, 6, 0, 0],
				[150, 222, 6.5, 0, 0],
				[180, 223, 6.5, 0, 0],
				[208, 217, 6.5, 0, 0],
				[229, 196, 6, 0, 0],
				[238, 172, 5.5, 0, 0],
				[240, 148, 5, 0, 0]
			],
			"head": [[276, 110, 18, -0.3, 0]],
			"eyes": [[276, 104, 11, 0, 0]],
			"belly": [[130, 232, 22, PI / 2, 0]],
			"skin": [[150, 215, 140, 0, 0]],
		},
	},
	"star":
	{
		"spine": [[138, 182, 28], [165, 186, 30], [192, 182, 28]],
		"range": [110, 250],
		"box": [100, 150, 130, 70],
		"marks": 40,
		"mouth": [158, 200, 14],
		"core": [165, 182, 18],
		"shade": 112,
		"places":
		{
			"legs":
			[
				[150, 184, 26, 2.64, 0],
				[180, 184, 26, 0.50, 0],
				[160, 190, 24, 2.24, 0],
				[170, 190, 24, 0.90, 0],
				[150, 170, 20, 2.57, 1],
				[180, 170, 20, 0.57, 1]
			],
			"pairs":
			[
				[158, 204, 16, 1.95, 0],
				[172, 204, 16, 1.19, 0],
				[132, 196, 14, 2.4, 0],
				[198, 196, 14, 0.74, 0],
				[140, 162, 13, 2.8, 1],
				[190, 162, 13, 0.34, 1]
			],
			"back": [[165, 166, 58, -PI / 2, 0]],
			"tail": [[165, 214, 10, PI / 2, 0]],
			"flanks":
			[[112, 176, 6, 0, 0], [84, 184, 5.5, 0, 0], [218, 176, 6, 0, 0], [246, 184, 5.5, 0, 0]],
			"head": [[165, 180, 30, -PI / 2, 0]],
			"eyes": [[165, 184, 13, 0, 0], [124, 178, 9, 0, 0], [206, 178, 9, 0, 0]],
			"belly": [[165, 200, 30, PI / 2, 0]],
			"skin": [[165, 184, 60, 0, 0]],
		},
	},
	"bell":
	{
		"dome": [165, 134, 74, 82],
		"range": [50, 200],
		"box": [85, 45, 160, 100],
		"marks": 90,
		"mouth": [157, 124, 16],
		"core": [165, 98, 22],
		"shade": 60,
		"places":
		{
			"legs":
			[
				[110, 128, 8, PI / 2, 0],
				[146, 128, 8, PI / 2, 0],
				[184, 128, 8, PI / 2, 0],
				[220, 128, 8, PI / 2, 0],
				[128, 128, 8, PI / 2, 1],
				[165, 128, 8, PI / 2, 1],
				[202, 128, 8, PI / 2, 1]
			],
			"pairs":
			[
				[100, 120, 7, 2.3, 0],
				[230, 120, 7, 0.84, 0],
				[120, 138, 6, 1.9, 0],
				[210, 138, 6, 1.24, 0],
				[92, 108, 6, 2.6, 1],
				[238, 108, 6, 0.54, 1]
			],
			"back": [[165, 92, 53, -PI / 2, 0]],
			"tail": [[165, 214, 8, PI / 2, 0]],
			"flanks":
			[
				[100, 128, 4.5, 0, 0],
				[119, 132, 5, 0, 0],
				[142, 135, 5.5, 0, 0],
				[165, 136, 6, 0, 0],
				[188, 135, 5.5, 0, 0],
				[211, 132, 5, 0, 0],
				[230, 128, 4.5, 0, 0]
			],
			"head": [[165, 100, 50, -PI / 2, 0]],
			"eyes": [[165, 113, 12, 0, 0], [124, 113, 8.5, 0, 0], [206, 113, 8.5, 0, 0]],
			"belly": [[165, 136, 40, PI / 2, 0]],
			"skin": [[165, 100, 80, 0, 0]],
		},
	},
}
## The outline of each drop, the sketch's DROPS: "lift" raises a drop that floats.
const DROPS := {
	"round": {"rx": 46.0, "ry": 46.0, "lobes": 0, "amp": 0.0, "turn": 0.0, "lift": 0.0},
	"long": {"rx": 31.0, "ry": 62.0, "lobes": 0, "amp": 0.0, "turn": 0.0, "lift": 0.0},
	"lobed": {"rx": 52.0, "ry": 48.0, "lobes": 5, "amp": 0.13, "turn": PI / 2, "lift": 0.0},
	"floating": {"rx": 46.0, "ry": 46.0, "lobes": 0, "amp": 0.0, "turn": 0.0, "lift": 40.0},
}
const DROP_SHADE := 50.0
## The places on a drop: how many on its flank and the size of its eye.
const DROP_FLANKS := 5
const DROP_EYE := 13.0
const DROP_POINTS := 90
## The ground: a hex seen from the side, the sketch's ground().
const GROUND := {"land_y": 256.0, "water_y": 262.0, "rx": 140.0, "ry": 27.0, "side": 13.0}
const GROUND_MARKS := 26
const SHADOW := Color("08202b", 0.3)


## What a picture holds, layer by layer from the back.
class Picture:
	extends RefCounted
	var ground: RefCounted = CreatureShapes.new()
	## The trunk or the drop, and the parts behind it.
	var body: RefCounted = CreatureShapes.new()
	## The glowing core of the drop.
	var core: RefCounted = CreatureShapes.new()
	## The parts in front of the trunk, the mouth and the shine of the drop.
	var front: RefCounted = CreatureShapes.new()
	## Where the body breathes from, at its feet, and where the core pulses from.
	var body_pivot := Vector2.ZERO
	var core_pivot := Vector2.ZERO

	func all_points() -> PackedVector2Array:
		var found := PackedVector2Array()
		for shapes: RefCounted in [ground, body, core, front]:
			found.append_array(shapes.points)
		return found


## The outline of the trunk and its length, once the bare body is drawn: parts keep their
## patterns inside it and size their hints by it.
var trunk := PackedVector2Array()
var body_length := WIDTH

var _form: RefCounted
var _plan: Dictionary
var _thickness: float
var _length: float
var _drop_palette: Dictionary
var _marks := SeedRng.new(SeedRng.derive(MARK_SEED, "creature_marks"))
var _axis_from := Vector2.ZERO
var _axis_to := Vector2.ZERO
var _size: float
## The Metabolism part that leads, and how thick it makes the trunk (x) and the legs (y).
var _lead: Dictionary
var _build := Vector2.ONE
## The form's parts without the parents of its fusions, which draw only inside them.
var _shown: Array[Dictionary] = []


func _init(form: RefCounted) -> void:
	_form = form
	_shown = FusionParts.without_fused_parents(form.parts)
	_plan = PLANS[form.plan]
	_thickness = form.thickness / 100.0
	_length = form.length / 100.0
	_size = form.size_percent / 100.0
	_drop_palette = CreaturePalettes.for_drop(form.planet)
	var gradient: Array = _plan["range"]
	_axis_from = at(Vector2(150, gradient[0]))
	_axis_to = at(Vector2(185, gradient[1]))
	_lead = MetabolismParts.leading(_shown)
	_build = MetabolismParts.build_of(_lead)


static func paint(form: RefCounted) -> Picture:
	return new(form)._picture()


## Place name → the places the form's plan gives to it, each {"at", "size", "dir", "far"}.
static func places_of(form: RefCounted) -> Dictionary:
	return new(form)._places()


## A point of the sketch's space, stretched by the proportions.
func at(point: Vector2) -> Vector2:
	return Vector2(
		CENTRE_X + (point.x - CENTRE_X) * _length, GROUND_Y - (GROUND_Y - point.y) * _thickness
	)


## The outline of a smooth tube through knots of [x, y, radius] in the sketch's space.
func tube(knots: Array) -> PackedVector2Array:
	var stretched: Array[Vector3] = []
	for knot: Array in knots:
		var point := at(Vector2(knot[0], knot[1]))
		stretched.append(Vector3(point.x, point.y, float(knot[2]) * _thickness))
	return tube_outline(stretched)


## The outline of a dome at x, y of the sketch's space: a round top and a scalloped rim.
func dome(x: float, y: float, rx: float, ry: float, peak: float = 0.0) -> PackedVector2Array:
	var base := at(Vector2(x, y))
	return dome_outline(base.x, base.y, rx * _length, ry * _thickness, peak)


## How far a limb from spot reaches along its direction to reach the ground.
func limb_reach(spot: Dictionary) -> float:
	var start: Vector2 = spot["at"]
	var size: float = spot["size"]
	var length := (GROUND_Y - start.y) / maxf(sin(float(spot["dir"])), LIMB_MIN_SLOPE)
	if _form.plan == FLOATING_PLAN:
		length *= LIMB_TRAIL
	return clampf(length, size * 2.0, size * LIMB_MAX_REACH)


## Paints outline as a part: a gradient of tones from light at the top to dark at the
## bottom, mark_count brush marks inside box, a rim of light on the top left and of shade
## on the bottom right.
func paint_part(
	shapes: RefCounted, outline: PackedVector2Array, tones: Array, box: Rect2, mark_count: int
) -> void:
	var colors := PackedColorArray()
	for point: Vector2 in outline:
		colors.append(_gradient(tones, point))
	shapes.add_polygon(outline, colors)
	_brush_marks(shapes, outline, tones, box, mark_count)
	_rim(shapes, outline, tones[2])


## True when the form holds a part with one of part_ids.
func holds_any(part_ids: Array[String]) -> bool:
	return _form.parts.any(func(part: Dictionary) -> bool: return part_ids.has(part["part"]))


func _picture() -> Picture:
	var picture := Picture.new()
	_ground(picture.ground)
	if _form.is_drop:
		_drop(picture)
	else:
		_bare_body(picture)
	_parts(picture)
	_reshape(picture)
	return picture


func _bare_body(picture: Picture) -> void:
	var skin := _skin()
	var outline: PackedVector2Array
	if _plan.has("spine"):
		var knots: Array = []
		for knot: Array in _plan["spine"]:
			knots.append([knot[0], knot[1], float(knot[2]) * _build.x])
		outline = tube(knots)
	else:
		var shape: Array = _plan["dome"]
		outline = dome(shape[0], shape[1], shape[2], float(shape[3]) * _build.x)
	trunk = outline
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		bounds = bounds.expand(point)
	body_length = bounds.size.x
	var box: Array = _plan["box"]
	var corner := at(Vector2(box[0], box[1]))
	var far_corner := at(Vector2(box[0] + box[2], box[1] + box[3]))
	var tones: Array = [
		skin[CreaturePalettes.LIGHT], skin[CreaturePalettes.BASE], skin[CreaturePalettes.DARK]
	]
	paint_part(picture.body, outline, tones, Rect2(corner, far_corner - corner), _plan["marks"])
	var core: Array = _plan["core"]
	picture.core_pivot = at(Vector2(core[0], core[1]))
	var glow: Color = _drop_palette[CreaturePalettes.GLOW]
	picture.core.add_disc(picture.core_pivot, core[2], Color(glow, 0.35), Color(glow, 0.0))
	picture.core.add_disc(picture.core_pivot, core[2] * 0.2, Color(glow, 0.5), Color(glow, 0.2))
	var mouth: Array = _plan["mouth"]
	_mouth(picture.front, at(Vector2(mouth[0], mouth[1])), mouth[2], skin[CreaturePalettes.DARK])
	picture.body_pivot = Vector2(CENTRE_X, GROUND_Y)


## Each part whose drawer is known draws itself in its own tones, leaned toward the skin,
## at the places BodyParts gives it. Of the Metabolism parts only the leading one draws in
## full; each other one is a hint. A drop draws no Metabolism part: its lead changes only
## the core.
func _parts(picture: Picture) -> void:
	var skin := _skin()
	var behind: RefCounted = CreatureShapes.new()
	var front: RefCounted = CreatureShapes.new()
	var places := _places()
	var by_kind := {}
	for entry: Dictionary in BodyParts.arranged(_drawn_parts(), places):
		var part: Dictionary = entry["part"]
		if part["kind"] == MetabolismParts.KIND:
			if _form.is_drop:
				continue
			if not part["fusion"]:
				if part["part"] != _lead.get("part", ""):
					continue
				# The lead keeps the trait unlocked last at a tie, which may not be the one drawn.
				part = _lead
		var kind: String = FUSION if part["fusion"] else part["kind"]
		if not by_kind.has(kind):
			by_kind[kind] = _drawers(kind)
		var drawer: Callable = (by_kind[kind] as Dictionary).get(part["part"], Callable())
		if not drawer.is_valid():
			continue
		drawer.call(self, behind, front, entry["places"], _palette_of(part, skin), part)
	var at_place := {}
	var hints: Array[Dictionary] = []
	if not _form.is_drop:
		hints = MetabolismParts.hinted(_shown, _lead)
	for hinted: Dictionary in hints:
		var place := MetabolismParts.hint_place(hinted)
		var index: int = at_place.get(place, 0)
		at_place[place] = index + 1
		MetabolismParts.hint(self, front, places, _palette_of(hinted, skin), hinted, index)
	behind.add_shapes(picture.body)
	picture.body = behind
	picture.front.add_shapes(front)


## Lifts the front half of a plan that bends for wings, then grows the creature by its
## size from its feet; the ground stays.
func _reshape(picture: Picture) -> void:
	var lift: Array = _plan.get("wing_lift", [])
	var lifts: bool = not lift.is_empty() and holds_any([WINGS])
	if not lifts and is_equal_approx(_size, 1.0):
		return
	var from_x := at(Vector2(lift[0], 0)).x if lifts else 0.0
	var to_x := at(Vector2(lift[1], 0)).x if lifts else 0.0
	var height: float = lift[2] if lifts else 0.0
	var growth := Transform2D(0.0, Vector2(_size, _size), 0.0, Vector2.ZERO)
	var reshaped := func(point: Vector2) -> Vector2:
		var raised := point
		if lifts:
			raised.y -= height * smoothstep(from_x, to_x, point.x)
		return picture.body_pivot + growth * (raised - picture.body_pivot)
	for shapes: RefCounted in [picture.body, picture.core, picture.front]:
		var moved := PackedVector2Array()
		for point: Vector2 in shapes.points:
			moved.append(reshaped.call(point))
		shapes.points = moved
	picture.core_pivot = reshaped.call(picture.core_pivot)


func _palette_of(part: Dictionary, skin: Dictionary) -> Dictionary:
	var own := CreaturePalettes.of(part["material"])
	return skin if own.is_empty() else CreaturePalettes.mixed(own, skin, PART_MIX)


## The parts to draw, in unlock order, with the fusions as FusionParts.with_bases gives
## them: of a part held twice only one, a fusion before the part it is drawn from, else the
## higher tier. Each eye part gets "eye_rank": 0 for the highest tier, which takes the eyes,
## 1 and up for the others, which each add a small pair beside them.
func _drawn_parts() -> Array[Dictionary]:
	var all := FusionParts.with_bases(_shown, _form.parts)
	var best := {}
	for part: Dictionary in all:
		var held: Dictionary = best.get(FusionParts.drawn_as(part), {})
		if held.is_empty() or FusionParts.rank(part) > FusionParts.rank(held):
			best[FusionParts.drawn_as(part)] = part
	var drawn: Array[Dictionary] = []
	for part: Dictionary in all:
		if is_same(best[FusionParts.drawn_as(part)], part):
			drawn.append(part)
	var eyes := drawn.filter(
		func(part: Dictionary) -> bool: return SenseParts.EYE_PARTS.has(FusionParts.drawn_as(part))
	)
	eyes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["tier"] > b["tier"])
	for rank: int in eyes.size():
		eyes[rank]["eye_rank"] = rank
	return drawn


func _drop(picture: Picture) -> void:
	var shape: Dictionary = DROPS[_form.drop]
	var rx: float = shape["rx"] * _length
	var ry: float = shape["ry"] * _thickness
	var centre := _drop_centre()
	var tones := _drop_palette
	var outline := _drop_ring(centre, rx, ry, shape, 1.0)
	trunk = outline
	var inner := _drop_ring(centre, rx, ry, shape, 0.6)
	var dark: Color = tones[CreaturePalettes.DARK]
	var middle := Color(tones[CreaturePalettes.BASE], 0.72)
	var edge_colors := PackedColorArray()
	var inner_colors := PackedColorArray()
	for i: int in outline.size():
		edge_colors.append(Color(dark, 0.95))
		inner_colors.append(middle)
	var light := Color(tones[CreaturePalettes.FIN][0], 0.55)
	picture.body.add_fan(centre + Vector2(0, ry * 0.1), light, inner, middle)
	picture.body.add_band(outline, edge_colors, inner, inner_colors)
	_rim(picture.body, outline, dark)
	_contents(picture.body, centre, rx, ry, shape)
	var glow: Color = tones[CreaturePalettes.GLOW]
	var core := minf(rx, ry)
	picture.core.add_disc(centre, core * 0.5, Color(glow, 0.7), Color(glow, 0.0))
	picture.core.add_disc(centre, core * 0.24, glow, glow)
	picture.core.add_disc(centre, core * 0.13, Color("fffdf0"), Color("fffdf0"))
	if not _lead.is_empty():
		MetabolismParts.change_core(picture.core, centre, core, _palette_of(_lead, tones), _lead)
	var shine := curve(
		centre + Vector2(-rx * 0.62, -ry * 0.3),
		centre + Vector2(-rx * 0.5, -ry * 0.62),
		centre + Vector2(-rx * 0.2, -ry * 0.72)
	)
	picture.front.add_stroke(shine, Color(1, 1, 1, 0.7), 5.0)
	picture.core_pivot = centre
	picture.body_pivot = Vector2(centre.x, centre.y + ry)


## What floats inside the drop: beads, rings, threads or sparks.
func _contents(
	shapes: RefCounted, centre: Vector2, rx: float, ry: float, shape: Dictionary
) -> void:
	var tones := _drop_palette
	var light: Color = tones[CreaturePalettes.LIGHT]
	var glow: Color = tones[CreaturePalettes.GLOW]
	match _form.contents:
		"beads":
			var rng := SeedRng.new(SeedRng.derive(9, "creature_beads"))
			for i: int in 16:
				var bead_at := _drop_point(
					centre, rx, ry, shape, i * 2.4, 0.5 + _fraction(rng) * 0.32
				)
				var radius := 2.0 + _fraction(rng) * 3.0
				shapes.add_disc(bead_at, radius, Color(light, 0.85), Color(light, 0.85))
		"rings":
			for scale: float in [0.42, 0.6, 0.78]:
				var ring := _drop_ring(centre, rx, ry, shape, scale)
				ring.append(ring[0])
				shapes.add_stroke(ring, Color(light, 0.6), 2.6)
		"threads":
			for i: int in 9:
				var angle := i * TAU / 9.0
				var bend := _drop_point(centre, rx, ry, shape, angle + 0.35, 0.5)
				var tip := _drop_point(centre, rx, ry, shape, angle, 0.86)
				shapes.add_stroke(curve(centre, bend, tip), Color(glow, 0.7), 2.4)
		_:
			for i: int in 5:
				var angle := (i * TAU - PI / 2) / 5.0
				var spark := _drop_point(centre, rx, ry, shape, angle, 0.62)
				shapes.add_disc(spark, 10.0, Color(glow, 0.75), Color(glow, 0.0))
				shapes.add_disc(spark, 4.0, light, light)


func _drop_ring(
	centre: Vector2, rx: float, ry: float, shape: Dictionary, scale: float
) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in DROP_POINTS:
		ring.append(_drop_point(centre, rx, ry, shape, i * TAU / DROP_POINTS, scale))
	return ring


## The point at angle t on the drop's outline, scaled by scale toward the centre; the lower
## half is flatter, as a drop sitting on the ground.
func _drop_point(
	centre: Vector2, rx: float, ry: float, shape: Dictionary, t: float, scale: float
) -> Vector2:
	var reach := (
		scale * (1.0 + float(shape["amp"]) * cos(int(shape["lobes"]) * t + float(shape["turn"])))
	)
	var down := sin(t)
	var squash := 0.8 if down > 0 else 1.0
	return centre + Vector2(cos(t) * rx * reach, down * ry * reach * squash)


func _ground(shapes: RefCounted) -> void:
	var water: bool = _form.plan == FLOATING_PLAN
	var palettes := PlanetPalettes.for_planet(_form.planet)
	var tones: Array = palettes["shallows" if water else "plains"]
	var y: float = GROUND["water_y" if water else "land_y"]
	var top := _hex(y)
	var side := PackedVector2Array([top[0], top[5], top[4], top[3]])
	for i: int in range(3, -1, -1):
		side.append(side[i] + Vector2(0, GROUND["side"]))
	var side_tone: Color = palettes["open_sea"][1] if water else (tones[0] as Color).darkened(0.35)
	shapes.add_polygon(side, _same(side_tone, side.size()))
	var top_tone: Color = tones[1] if water else tones[3]
	shapes.add_polygon(top, _same(top_tone, top.size()))
	var rng := SeedRng.new(SeedRng.derive(5, "creature_ground"))
	for i: int in GROUND_MARKS:
		var mark_at := Vector2(60 + _fraction(rng) * 205, y - 19 + _fraction(rng) * 38)
		if water:
			var wave := curve(mark_at, mark_at + Vector2(6, -3), mark_at + Vector2(12, 0))
			shapes.add_stroke(wave, Color(tones[4], 0.5), 2.0)
		else:
			var blade := PackedVector2Array(
				[mark_at, mark_at + Vector2(2, -6), mark_at + Vector2(4, 0)]
			)
			shapes.add_stroke(blade, tones[4] if i % 2 else tones[1], 2.0)
	var shade: float = DROP_SHADE if _form.is_drop else float(_plan["shade"]) * _length * _size
	var shadow := PackedVector2Array()
	for i: int in CreatureShapes.DISC_STEPS:
		var angle := TAU * i / CreatureShapes.DISC_STEPS
		shadow.append(
			Vector2(CENTRE_X + cos(angle) * shade, y + 1 + sin(angle) * (8.0 if water else 13.0))
		)
	shapes.add_fan(Vector2(CENTRE_X, y + 1), SHADOW, shadow, Color(SHADOW, SHADOW.a * 0.4))


func _hex(y: float) -> PackedVector2Array:
	var hex := PackedVector2Array()
	for corner: Vector2 in [
		Vector2(-1, 0),
		Vector2(-0.5, -1),
		Vector2(0.5, -1),
		Vector2(1, 0),
		Vector2(0.5, 1),
		Vector2(-0.5, 1)
	]:
		hex.append(Vector2(CENTRE_X + corner.x * GROUND["rx"], y + corner.y * GROUND["ry"]))
	return hex


func _places() -> Dictionary:
	var found := _drop_places() if _form.is_drop else _plan_places()
	found["eyes"] = _eye_places(found["eyes"])
	return found


func _plan_places() -> Dictionary:
	var found := {}
	for name: String in PLACES:
		var spots: Array[Dictionary] = []
		for spot: Array in _plan["places"][name]:
			(
				spots
				. append(
					{
						"at": at(Vector2(spot[0], spot[1])),
						"size": float(spot[2]) * _thickness * (_build.y if name == "legs" else 1.0),
						"dir": float(spot[3]),
						"far": int(spot[4]) == 1,
					}
				)
			)
		found[name] = spots
	return found


## The places on the drop, which has no head: the eye where the sketch's drop has it, the
## head parts on its top front, the flanks along its lower side and the legs under it.
func _drop_places() -> Dictionary:
	var shape: Dictionary = DROPS[_form.drop]
	var rx: float = shape["rx"] * _length
	var ry: float = shape["ry"] * _thickness
	var centre := _drop_centre()
	var bottom := centre.y + ry * 0.8
	var flanks: Array[Dictionary] = []
	for i: int in DROP_FLANKS:
		var angle := PI * (0.85 - 0.7 * i / (DROP_FLANKS - 1.0))
		flanks.append(_spot(_drop_point(centre, rx, ry, shape, angle, 0.72), 6.0, 0.0, false))
	var legs: Array[Dictionary] = []
	for side: float in [-0.45, 0.45, -0.2, 0.2]:
		legs.append(_spot(Vector2(centre.x + rx * side, bottom), 8.0, PI / 2, absf(side) < 0.3))
	var head := minf(rx, ry) * 0.5
	var eyes: Array[Dictionary] = [
		_spot(centre + Vector2(rx * 0.5, -ry * 0.22), DROP_EYE, 0.0, false)
	]
	return {
		"legs": legs,
		"back": [_spot(centre - Vector2(0, ry), rx * 0.6, -PI / 2, false)],
		"tail": [_spot(centre - Vector2(rx, 0), 6.0, PI, false)],
		"flanks": flanks,
		"head": [_spot(centre + Vector2(rx * 0.3, -ry * 0.55), head, -0.9, false)],
		"eyes": eyes,
		"belly": [_spot(Vector2(centre.x, bottom - ry * 0.1), rx * 0.5, PI / 2, false)],
		"skin": [_spot(centre, rx, 0.0, false)],
	}


func _drop_centre() -> Vector2:
	var shape: Dictionary = DROPS[_form.drop]
	var ry: float = shape["ry"] * _thickness
	return Vector2(CENTRE_X, GROUND_Y + 4.0 - ry * 0.8 - float(shape["lift"]))


func _spot(spot_at: Vector2, size: float, dir: float, far: bool) -> Dictionary:
	return {"at": spot_at, "size": size, "dir": dir, "far": far}


## The eyes of the form's eye setting, from the plan's eye anchors: the first anchor is the
## main eye; a plan with eyes all around has two more at its sides.
func _eye_places(anchors: Array[Dictionary]) -> Array[Dictionary]:
	var main: Dictionary = anchors[0]
	var size: float = main["size"]
	var eyes: Array[Dictionary] = []
	match _form.eyes:
		"one_big":
			eyes.append(_eye(main["at"], size * 1.3, false))
		"pair":
			if anchors.size() >= 3:
				eyes.append_array([anchors[1], anchors[2]])
			else:
				eyes.append(main)
				eyes.append(_eye(main["at"] + Vector2(-1.1, -0.2) * size, size * 0.85, true))
		_:
			for anchor: Dictionary in anchors:
				var small: float = anchor["size"] * 0.55
				for offset: Vector2 in [Vector2.ZERO, Vector2(-2.2, -0.7), Vector2(2.2, -0.7)]:
					eyes.append(_eye(anchor["at"] + offset * small, small, false))
	return eyes


func _eye(eye_at: Vector2, size: float, far: bool) -> Dictionary:
	return _spot(eye_at, size, 0.0, far)


## The palette of the skin: the material of the Body part with the highest tier, or the
## drop's colours when that material has no tones.
func _skin() -> Dictionary:
	var skin := CreaturePalettes.of(_form.skin_material())
	return _drop_palette if skin.is_empty() else skin


static func _drawers(kind: String) -> Dictionary:
	match kind:
		"body":
			return BodyParts.drawers()
		"sense":
			return SenseParts.drawers()
		"metabolism":
			return MetabolismParts.drawers()
		FUSION:
			return FusionParts.drawers()
	return {}


func _mouth(shapes: RefCounted, mouth_at: Vector2, width: float, color: Color) -> void:
	var line := curve(
		mouth_at,
		mouth_at + Vector2(width * 0.55, width * 0.42),
		mouth_at + Vector2(width, -width * 0.12)
	)
	shapes.add_stroke(line, color, MOUTH_WIDTH)


func _gradient(tones: Array, point: Vector2) -> Color:
	var axis := _axis_to - _axis_from
	var t := clampf((point - _axis_from).dot(axis) / axis.length_squared(), 0.0, 1.0)
	if t < GRADIENT_MIDDLE:
		return (tones[0] as Color).lerp(tones[1], t / GRADIENT_MIDDLE)
	return (tones[1] as Color).lerp(tones[2], (t - GRADIENT_MIDDLE) / (1.0 - GRADIENT_MIDDLE))


## Short curved strokes of the light and the dark tone, as a brush leaves them; only those
## that lie inside the outline.
func _brush_marks(
	shapes: RefCounted, outline: PackedVector2Array, tones: Array, box: Rect2, count: int
) -> void:
	for i: int in count:
		var start := box.position + Vector2(_fraction(_marks), _fraction(_marks)) * box.size
		var width := 5.0 + _fraction(_marks) * 10.0
		var bend := Vector2(width / 2, -3.0 - _fraction(_marks) * 3.0)
		var end := Vector2(width, _fraction(_marks) * 2.0)
		var tone: Color = tones[0] if _fraction(_marks) < 0.55 else tones[2]
		var alpha := 0.12 + _fraction(_marks) * 0.22
		var stroke := 2.0 + _fraction(_marks) * 3.0
		var inside := (
			Geometry2D.is_point_in_polygon(start, outline)
			and Geometry2D.is_point_in_polygon(start + end, outline)
		)
		if inside:
			shapes.add_stroke(curve(start, start + bend, start + end), Color(tone, alpha), stroke)


## A band inside the outline: light where the edge faces the top left, shade where it faces
## away, fading to nothing inward.
func _rim(shapes: RefCounted, outline: PackedVector2Array, dark: Color) -> void:
	var count := outline.size()
	var winding := 1.0 if _area(outline) > 0.0 else -1.0
	var light_from := LIGHT_FROM.normalized()
	var inner := PackedVector2Array()
	var outer_colors := PackedColorArray()
	var inner_colors := PackedColorArray()
	for i: int in count:
		var tangent := (outline[(i + 1) % count] - outline[(i - 1 + count) % count]).normalized()
		var outward := tangent.orthogonal() * winding
		var facing := outward.dot(light_from)
		var color := Color(RIM_LIGHT, RIM_ALPHA * facing)
		var width := RIM_LIGHT_WIDTH
		if facing < 0.0:
			color = Color(dark, -RIM_ALPHA * facing)
			width = RIM_DARK_WIDTH
		inner.append(outline[i] - outward * width)
		outer_colors.append(color)
		inner_colors.append(Color(color, 0.0))
	shapes.add_band(outline, outer_colors, inner, inner_colors)


static func tube_outline(knots: Array[Vector3]) -> PackedVector2Array:
	var line := _spine(knots)
	var count := line.size()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i: int in count:
		var angle := _angle_at(line, i)
		var radius := maxf(line[i].z, 0.5)
		var side := Vector2(sin(angle), -cos(angle)) * radius
		left.append(Vector2(line[i].x, line[i].y) + side)
		right.append(Vector2(line[i].x, line[i].y) - side)
	right.reverse()
	var outline := left
	outline.append_array(_cap(line, count - 1, -PI / 2))
	outline.append_array(right)
	outline.append_array(_cap(line, 0, PI / 2))
	return outline


static func dome_outline(
	x: float, y: float, rx: float, ry: float, peak: float = 0.0
) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i: int in 41:
		var t := PI * (1.0 - i / 40.0)
		var rise := sin(t)
		outline.append(
			Vector2(x + cos(t) * rx, y - pow(rise, 0.8) * ry - peak * maxf(0.0, rise - 0.6) * 2.5)
		)
	for i: int in range(1, 30):
		var t := i / 30.0
		outline.append(
			Vector2(x + rx - 2 * rx * t, y + 9 * sin(PI * t) + 3.2 * absf(sin(t * PI * 6)))
		)
	return outline


## A fan from a root at x, y: rays toward dir across spread, with a scalloped edge
## between them. Returns {"outline", "rays"}, each ray [from, to].
static func fan(
	root: Vector2, dir: float, spread: float, reach: float, rays: int, frill: float
) -> Dictionary:
	var outline := PackedVector2Array([root])
	var lines: Array[PackedVector2Array] = []
	var last := root
	for i: int in rays + 1:
		var angle := dir - spread / 2 + spread * i / rays
		var tip_reach := reach * (0.72 + 0.28 * sin(PI * (i + 0.4) / (rays + 0.8)))
		var tip := root + Vector2.from_angle(angle) * tip_reach
		if i > 0:
			var dip := (
				root + Vector2.from_angle(angle - spread / rays / 2) * tip_reach * (1 - frill)
			)
			var edge := curve(last, dip, tip)
			outline.append_array(edge.slice(1))
		else:
			outline.append(tip)
		lines.append(PackedVector2Array([root + Vector2.from_angle(angle) * reach * 0.25, tip]))
		last = tip
	return {"outline": outline, "rays": lines}


static func _spine(knots: Array[Vector3]) -> Array[Vector3]:
	var line: Array[Vector3] = []
	var count := knots.size()
	for i: int in count - 1:
		var a := knots[maxi(i - 1, 0)]
		var b := knots[i]
		var c := knots[i + 1]
		var d := knots[mini(i + 2, count - 1)]
		for step: int in 10:
			var t := step / 10.0
			line.append(
				(
					0.5
					* (
						2 * b
						+ (c - a) * t
						+ (2 * a - 5 * b + 4 * c - d) * t * t
						+ (3 * b - a - 3 * c + d) * t * t * t
					)
				)
			)
	line.append(knots[-1])
	return line


static func _angle_at(line: Array[Vector3], i: int) -> float:
	var before := line[maxi(0, i - 1)]
	var after := line[mini(line.size() - 1, i + 1)]
	return atan2(after.y - before.y, after.x - before.x)


static func _cap(line: Array[Vector3], i: int, from: float) -> PackedVector2Array:
	var cap := PackedVector2Array()
	for k: int in 9:
		var angle := _angle_at(line, i) + from + PI * (k + 1) / 10.0
		cap.append(Vector2(line[i].x, line[i].y) + Vector2.from_angle(angle) * line[i].z)
	return cap


static func curve(from: Vector2, bend: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in CURVE_STEPS + 1:
		var t := float(step) / CURVE_STEPS
		points.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))
	return points


static func _area(outline: PackedVector2Array) -> float:
	var sum := 0.0
	for i: int in outline.size():
		sum += outline[i].cross(outline[(i + 1) % outline.size()])
	return sum / 2.0


static func _same(color: Color, count: int) -> PackedColorArray:
	var colors := PackedColorArray()
	for i: int in count:
		colors.append(color)
	return colors


static func _fraction(rng: SeedRng) -> float:
	return rng.next_int(1000) / 1000.0
