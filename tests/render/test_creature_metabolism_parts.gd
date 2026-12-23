# gdlint: disable=max-public-methods
extends "res://tests/test_case.gd"

const BodyParts := preload("res://src/render/creature_body_parts.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePainter := preload("res://src/render/creature_painter.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const CreatureShapes := preload("res://src/render/creature_shapes.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const MetabolismParts := preload("res://src/render/creature_metabolism_parts.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED := 42
const VIEW_SIZE := Vector2(720, 420)
## How far above the trunk a sail must reach.
const SAIL_RISE := 8.0
const BODY := {"id": "made_up_fins", "kind": "body", "tier": 1, "part": "fins", "material": "frost"}
const PARTS: Array[String] = [
	"gills",
	"vent_gills",
	"roots",
	"fat_store",
	"gas_bladder",
	"spore_sacs",
	"venom_glands",
	"ink_sac",
	"strainer",
	"gut",
	"lungs",
	"cells",
	"blood",
	"gizzard",
	"sun_skin",
	"symbiont_gut",
	"electric_organ",
	"scavenger_stomach",
	"hunter_stomach",
	"ore_gut",
	"sleep_heart",
]

## The parts that sit on the outside and once hardly showed at Tier 1 (issue #581).
const FAINT_PARTS: Array[String] = [
	"gills", "vent_gills", "roots", "venom_glands", "spore_sacs", "ink_sac", "blood"
]
const SHOWN_AREA := 400.0

var _planet: RefCounted = PlanetGenerator.generate(SEED, true)


func test_every_part_of_the_issue_and_of_the_words_has_a_drawer() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/trait_words.json")
	)
	var ids: Array = words["parts"]["metabolism"].map(
		func(part: Dictionary) -> String: return part["id"]
	)
	var drawn: Array = MetabolismParts.drawers().keys()
	ids.sort()
	drawn.sort()
	var listed: Array = PARTS.duplicate()
	listed.sort()
	assert_eq(drawn, ids)
	assert_eq(drawn, listed)


func test_every_part_draws_inside_the_view_on_every_plan_and_tier() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	tree.root.add_child(view)
	var area := Rect2(Vector2.ZERO, VIEW_SIZE)
	for plan: String in CreatureForm.PLANS:
		var bare := CreaturePainter.paint(_form(plan, false, [])).all_points()
		for part: String in PARTS:
			for tier: int in range(1, 6):
				var form := _form(plan, false, [_trait(part, tier)])
				var label := "%s %s %d" % [plan, part, tier]
				assert_true(CreaturePainter.paint(form).all_points() != bare, label)
				view.show_form(form)
				var outside := Array(view.drawn_points()).filter(
					func(point: Vector2) -> bool: return not area.has_point(point)
				)
				assert_eq(outside, [], label)
	view.free()


func test_tier_one_and_tier_five_differ() -> void:
	for plan: String in CreatureForm.PLANS:
		for part: String in PARTS:
			var low := CreaturePainter.paint(_form(plan, false, [_trait(part, 1)]))
			var high := CreaturePainter.paint(_form(plan, false, [_trait(part, 5)]))
			assert_true(low.all_points() != high.all_points(), "%s %s" % [plan, part])


func test_the_same_form_gives_the_same_shapes() -> void:
	for part: String in PARTS:
		var form := _form("walker", false, [_trait(part, 3)])
		var first := CreaturePainter.paint(form)
		var second := CreaturePainter.paint(form)
		assert_eq(first.all_points(), second.all_points(), part)
		assert_eq(first.front.colors, second.front.colors, part)


## The highest tier leads, the last unlocked at a tie; the others are one small glow each.
func test_of_three_metabolisms_only_the_leading_one_draws_in_full() -> void:
	var three := [_trait("gut", 1), _trait("hunter_stomach", 3), _trait("ore_gut", 3)]
	var lead_only := [_trait("ore_gut", 3)]
	for plan: String in CreatureForm.PLANS:
		var full := CreaturePainter.paint(_form(plan, false, three))
		var alone := CreaturePainter.paint(_form(plan, false, lead_only))
		assert_eq(full.body.points, alone.body.points, plan)
		var size: int = alone.front.points.size()
		assert_eq(full.front.points.slice(0, size), alone.front.points, plan)
		var hint := CreatureShapes.DISC_STEPS + 1
		var extra: PackedVector2Array = full.front.points.slice(size)
		assert_eq(extra.size(), 2 * hint, plan)
		var length := _bounds(alone.body.points).size.x
		for i: int in 2:
			var width := _bounds(extra.slice(i * hint, (i + 1) * hint)).size.x
			assert_true(width <= length / 10.0 + 0.01, "%s hint %d" % [plan, i])


## Six hints, five of them on the one spot of the skin, stay on the body.
func test_many_hints_stay_on_the_body() -> void:
	var traits := [_trait("hunter_stomach", 3)]
	for part: String in ["gut", "lungs", "cells", "blood", "sleep_heart", "gills"]:
		traits.append(_trait(part, 1))
	for plan: String in CreatureForm.PLANS:
		var full := CreaturePainter.paint(_form(plan, false, traits))
		var alone := CreaturePainter.paint(_form(plan, false, [traits[0]]))
		var body := _bounds(alone.body.points)
		var extra: PackedVector2Array = full.front.points.slice(alone.front.points.size())
		var hint := CreatureShapes.DISC_STEPS + 1
		assert_eq(extra.size(), 6 * hint, plan)
		for i: int in 6:
			var centre := _bounds(extra.slice(i * hint, (i + 1) * hint)).get_center()
			assert_true(body.has_point(centre), "%s hint %d at %s" % [plan, i, centre])


func test_the_same_part_twice_draws_once_and_a_fusion_never_leads() -> void:
	var parts: Array[Dictionary] = [
		_part("gut", 2),
		_part("gut", 1),
		_part("cells", 1),
		_part("blood", 5).merged({"fusion": true}, true)
	]
	var lead := MetabolismParts.leading(parts)
	assert_eq([lead["part"], lead["tier"]], ["gut", 2])
	var hints := MetabolismParts.hinted(parts, lead)
	assert_eq(hints.map(func(part: Dictionary) -> String: return part["part"]), ["cells"])


func test_two_traits_with_the_same_part_and_tier_draw_the_later_one() -> void:
	var first := _trait("gut", 1)
	var later := _trait("gut", 1).merged({"id": "made_up_later_gut", "material": "basalt"}, true)
	for plan: String in CreatureForm.PLANS:
		var both: RefCounted = CreaturePainter.paint(_form(plan, false, [first, later]))
		var alone: RefCounted = CreaturePainter.paint(_form(plan, false, [later]))
		assert_eq(both.front.points, alone.front.points, plan)
		assert_eq(both.front.colors, alone.front.colors, plan)
		assert_eq(both.body.points, alone.body.points, plan)
		assert_eq(both.body.colors, alone.body.colors, plan)


func test_a_hunter_is_lean_and_an_ore_gut_heavy() -> void:
	for build: Vector2 in MetabolismParts.BUILDS.values():
		assert_true(build.x >= 0.75 and build.x <= 1.25 and build.y >= 0.75 and build.y <= 1.25)
	for plan: String in CreatureForm.PLANS:
		var legs: Array[float] = []
		var heights: Array[float] = []
		var lengths: Array[float] = []
		for lead: Array in [["hunter_stomach", 1], [], ["ore_gut", 1]]:
			var traits := [] if lead.is_empty() else [_trait(lead[0], lead[1])]
			var form := _form(plan, false, traits)
			legs.append(CreaturePainter.places_of(form)["legs"][0]["size"])
			var body := _bounds(CreaturePainter.paint(form).body.points)
			heights.append(body.size.y)
			lengths.append(body.size.x)
		assert_true(legs[0] < legs[1] and legs[1] < legs[2], "%s legs %s" % [plan, legs])
		assert_true(heights[0] < heights[1], "%s lean trunk %s" % [plan, heights])
		assert_true(heights[1] < heights[2], "%s heavy trunk %s" % [plan, heights])
		if plan == "bell":
			assert_eq(lengths[0], lengths[2], "a bell grows thicker, not longer")


func test_every_part_changes_the_core_of_every_drop() -> void:
	for plan: String in CreatureForm.PLANS:
		var bare := CreaturePainter.paint(_form(plan, true, []))
		for part: String in PARTS:
			var drop := CreaturePainter.paint(
				_form(
					plan,
					true,
					[_trait(part, 2), _trait(PARTS[0] if part != PARTS[0] else PARTS[1], 1)]
				)
			)
			assert_true(drop.core.points.size() > bare.core.points.size(), "%s %s" % [plan, part])
			assert_eq(
				drop.body.points, bare.body.points, "%s %s draws only in the core" % [plan, part]
			)
			assert_eq(
				drop.front.points, bare.front.points, "%s %s draws no hint on a drop" % [plan, part]
			)


## Each part that once drew too faint shows at Tier 1: its drawer adds a drawn area of at
## least SHOWN_AREA, as area × mean alpha, on every plan. Roots count only below the trunk,
## since the trunk covers the rest.
func test_faint_parts_show_at_tier_one_on_every_plan() -> void:
	for plan: String in CreatureForm.PLANS:
		for part: String in FAINT_PARTS:
			var form := _form(plan, false, [_trait(part, 1)])
			var painter := CreaturePainter.new(form)
			painter._picture()
			var behind := CreatureShapes.new()
			var front := CreatureShapes.new()
			var drawer: Callable = MetabolismParts.drawers()[part]
			drawer.call(
				painter,
				behind,
				front,
				CreaturePainter.places_of(form),
				CreaturePalettes.of("copper"),
				_part(part, 1)
			)
			var trunk: PackedVector2Array = painter.trunk if part == "roots" else []
			var area := _drawn_area(behind, trunk) + _drawn_area(front, trunk)
			assert_true(area >= SHOWN_AREA, "%s %s draws %.0f" % [plan, part, area])


func test_every_handwritten_metabolism_has_a_look_of_known_words() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/trait_words.json")
	)
	var parts: Array[String] = []
	for kind: String in words["parts"]:
		for part: Dictionary in words["parts"][kind]:
			parts.append(part["id"])
	for fusion: Dictionary in words["fusions"]:
		parts.append(fusion["id"])
	var materials: Array = words["materials"].map(
		func(material: Dictionary) -> String: return material["id"]
	)
	var looks := CreatureForm.looks()
	var traits: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/traits.json"))
	for entry: Dictionary in traits:
		if entry.get("kind", "") == MetabolismParts.KIND and not entry.has("part"):
			assert_true(looks.has(entry["id"]), "%s has no look" % entry["id"])
	for id: String in looks:
		assert_true(parts.has(looks[id]["part"]), "%s part %s" % [id, looks[id]["part"]])
		assert_true(
			materials.has(looks[id]["material"]), "%s material %s" % [id, looks[id]["material"]]
		)


## The cause of the owner's report on 23 Dec 2026: Sun Sail drew only faint veins, no sail.
func test_sun_sail_grows_a_sail_above_the_back_on_every_plan() -> void:
	for plan: String in CreatureForm.PLANS:
		var sail := _sail_of(plan, [_real("fin_tail"), _real("sun_sail")])
		assert_true(sail["points"].size() > 0, "%s draws a sail" % plan)
		assert_true(_rises(sail["points"], sail["trunk"]), "%s sail above the back" % plan)


func test_a_shell_does_not_hide_the_sail() -> void:
	for plan: String in CreatureForm.PLANS:
		var sail := _sail_of(plan, [_real("squat_shell"), _real("sun_sail")])
		var front: PackedVector2Array = sail["front"]
		var points: PackedVector2Array = sail["points"]
		assert_true(points.size() > 0, plan)
		assert_eq(front.slice(front.size() - points.size()), points, "%s sail last" % plan)


## Another leading metabolism makes the sail half as big, and it takes the place of its hint.
func test_a_sail_that_does_not_lead_is_smaller_and_replaces_its_hint() -> void:
	var tail := _real("fin_tail")
	for plan: String in CreatureForm.PLANS:
		var leading := _sail_of(plan, [tail, _real("sun_sail")])
		var hinted := _sail_of(plan, [tail, _real("sun_sail"), _trait("gut", 3)])
		assert_true(hinted["points"].size() > 0, plan)
		var full := _bounds(leading["points"]).size
		var half := _bounds(hinted["points"]).size
		assert_true(half.x < full.x and half.y < full.y, "%s %s < %s" % [plan, half, full])
		assert_eq(hinted["missing"].size(), CreatureShapes.DISC_STEPS + 1, "%s no hint" % plan)


## Light Lattice has the same part as Sun Sail and leads when unlocked last.
func test_a_lead_of_the_same_part_leaves_a_smaller_sail() -> void:
	var tail := _real("fin_tail")
	for plan: String in CreatureForm.PLANS:
		var leading := _sail_of(plan, [tail, _real("sun_sail")])
		var hinted := _sail_of(plan, [tail, _real("sun_sail"), _real("light_lattice")])
		assert_true(hinted["points"].size() > 0, plan)
		var full := _bounds(leading["points"]).size
		var half := _bounds(hinted["points"]).size
		assert_true(half.x < full.x and half.y < full.y, "%s %s < %s" % [plan, half, full])


func test_a_body_sail_and_sun_sail_draw_one_sail() -> void:
	var body_sail := {
		"id": "made_up_sail", "kind": "body", "tier": 2, "part": "sail", "material": "frost"
	}
	for plan: String in CreatureForm.PLANS:
		var sail := _sail_of(plan, [body_sail, _real("sun_sail")])
		assert_eq(sail["points"].size(), 0, plan)
		assert_eq(sail["missing"].size(), 0, plan)


func test_a_drop_with_sun_sail_stays_a_drop_and_draws_no_sail() -> void:
	var form: RefCounted = CreatureForm.of(SEED, _planet, [_real("sun_sail")])
	assert_true(form.is_drop)
	for plan: String in CreatureForm.PLANS:
		var drop: RefCounted = form.on_plan(plan, true)
		assert_eq(
			CreaturePainter.paint(drop).front.points,
			CreaturePainter.paint(_without_outsides(drop)).front.points,
			plan
		)


func test_every_part_gives_every_drop_a_belly_in_its_own_colour() -> void:
	var drop_tones := CreaturePalettes.for_drop(_planet)
	var own := CreaturePalettes.of(_trait("gut", 1)["material"])
	var tones := CreaturePalettes.mixed(own, drop_tones, CreaturePainter.PART_MIX)
	var belly := Color(tones[CreaturePalettes.BASE], MetabolismParts.BELLY_ALPHA)
	for plan: String in CreatureForm.PLANS:
		var bare := CreaturePainter.paint(_form(plan, true, []))
		assert_true(not bare.core.colors.has(belly), "%s bare" % plan)
		for part: String in PARTS:
			var drop := CreaturePainter.paint(_form(plan, true, [_trait(part, 2)]))
			assert_true(drop.core.colors.has(belly), "%s %s" % [plan, part])


func test_every_outside_part_has_a_body_drawer() -> void:
	var looks := CreatureForm.looks()
	var drawers := BodyParts.drawers()
	var outsides := 0
	for id: String in looks:
		if looks[id].has("outside"):
			outsides += 1
			assert_true(drawers.has(looks[id]["outside"]), "%s %s" % [id, looks[id]["outside"]])
	assert_true(outsides > 0)


func test_the_sail_draws_inside_the_view_on_every_plan_and_tier() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	tree.root.add_child(view)
	var area := Rect2(Vector2.ZERO, VIEW_SIZE)
	for plan: String in CreatureForm.PLANS:
		for tier: int in range(1, 6):
			var sail := _real("sun_sail").merged({"tier": tier}, true)
			view.show_form(
				CreatureForm.of(SEED, _planet, [_real("fin_tail"), sail]).on_plan(plan, false)
			)
			var outside := Array(view.drawn_points()).filter(
				func(point: Vector2) -> bool: return not area.has_point(point)
			)
			assert_eq(outside, [], "%s %d" % [plan, tier])
	view.free()


## What the outside parts of traits add to the front on plan: "points", the sail's points;
## "missing", the points they take away, such as a hint; "front", all front points; and
## "trunk", the outline of the trunk.
func _sail_of(plan: String, traits: Array) -> Dictionary:
	var form: RefCounted = CreatureForm.of(SEED, _planet, traits).on_plan(plan, false)
	var painter: RefCounted = CreaturePainter.new(form)
	var front: PackedVector2Array = painter._picture().front.points
	var plain: PackedVector2Array = CreaturePainter.paint(_without_outsides(form)).front.points
	return {
		"points": _not_in(front, plain),
		"missing": _not_in(plain, front),
		"front": front,
		"trunk": painter.trunk,
	}


func _without_outsides(form: RefCounted) -> RefCounted:
	var copy: RefCounted = form.on_plan(form.plan, form.is_drop)
	for part: Dictionary in copy.parts:
		part["outside"] = ""
	return copy


func _not_in(points: PackedVector2Array, others: PackedVector2Array) -> PackedVector2Array:
	var known := {}
	for point: Vector2 in others:
		known[point] = true
	var found := PackedVector2Array()
	for point: Vector2 in points:
		if not known.has(point):
			found.append(point)
	return found


## True when a point lies at least SAIL_RISE above the top of the trunk at the same x.
func _rises(points: PackedVector2Array, trunk: PackedVector2Array) -> bool:
	for point: Vector2 in points:
		var top := INF
		for i: int in trunk.size():
			var a := trunk[i]
			var b := trunk[(i + 1) % trunk.size()]
			if a.x == b.x or point.x < minf(a.x, b.x) or point.x > maxf(a.x, b.x):
				continue
			top = minf(top, lerpf(a.y, b.y, (point.x - a.x) / (b.x - a.x)))
		if top < INF and top - point.y >= SAIL_RISE:
			return true
	return false


func _real(id: String) -> Dictionary:
	var traits: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/traits.json"))
	for entry: Dictionary in traits:
		if entry["id"] == id:
			return entry
	return {}


func _form(plan: String, is_drop: bool, traits: Array) -> RefCounted:
	var all: Array = [BODY]
	all.append_array(traits)
	return CreatureForm.of(SEED, _planet, all).on_plan(plan, is_drop)


func _trait(part: String, tier: int) -> Dictionary:
	return {
		"id": "made_up_" + part,
		"kind": "metabolism",
		"tier": tier,
		"part": part,
		"material": "copper"
	}


func _part(part: String, tier: int) -> Dictionary:
	return _trait(part, tier).merged({"fusion": false}, true)


## The sum over the triangles of shapes of area × mean alpha. With a trunk, only the
## triangles whose centre lies below the trunk's lower edge at the same x count.
func _drawn_area(shapes: RefCounted, trunk: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in range(0, shapes.indices.size(), 3):
		var a: Vector2 = shapes.points[shapes.indices[i]]
		var b: Vector2 = shapes.points[shapes.indices[i + 1]]
		var c: Vector2 = shapes.points[shapes.indices[i + 2]]
		var centre := (a + b + c) / 3.0
		if not trunk.is_empty() and centre.y <= _lower_edge(trunk, centre.x):
			continue
		var alpha: float = (
			(
				shapes.colors[shapes.indices[i]].a
				+ shapes.colors[shapes.indices[i + 1]].a
				+ shapes.colors[shapes.indices[i + 2]].a
			)
			/ 3.0
		)
		total += absf((b - a).cross(c - a)) / 2.0 * alpha
	return total


## The lowest y of the outline at x, or -INF where the outline does not reach x.
func _lower_edge(outline: PackedVector2Array, x: float) -> float:
	var lowest := -INF
	for i: int in outline.size():
		var from := outline[i]
		var to := outline[(i + 1) % outline.size()]
		if (from.x - x) * (to.x - x) > 0.0 or is_equal_approx(from.x, to.x):
			continue
		lowest = maxf(lowest, lerpf(from.y, to.y, (x - from.x) / (to.x - from.x)))
	return lowest


func _bounds(points: PackedVector2Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	return bounds
