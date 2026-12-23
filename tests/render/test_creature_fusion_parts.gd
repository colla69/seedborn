extends "res://tests/test_case.gd"

const BodyParts := preload("res://src/render/creature_body_parts.gd")
const FusionParts := preload("res://src/render/creature_fusion_parts.gd")
const MetabolismParts := preload("res://src/render/creature_metabolism_parts.gd")
const SenseParts := preload("res://src/render/creature_sense_parts.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePainter := preload("res://src/render/creature_painter.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED := 42
const VIEW_SIZE := Vector2(720, 420)
const FUSION_TIERS: Array[int] = [4, 5]
## How far a part may reach past the bare body, in the painter's space: a third of its width.
const PART_MARGIN := CreaturePainter.WIDTH / 3.0

var _from := {}


func test_every_fusion_has_a_drawer() -> void:
	var ids := _fusions().keys()
	assert_eq(ids.size(), 24)
	var drawers := FusionParts.drawers()
	for id: String in ids:
		assert_true(drawers.has(id), "%s has no drawer" % id)
	assert_eq(drawers.size(), ids.size())


## Each fusion on each plan at tiers 4 and 5 adds shapes, near the body and inside the view.
func test_every_fusion_draws_inside_the_view_on_every_plan() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	tree.root.add_child(view)
	var view_box := Rect2(Vector2.ZERO, VIEW_SIZE)
	for plan: String in CreatureForm.PLANS:
		var bare_points := CreaturePainter.paint(_form([], plan)).all_points()
		var near_body := Rect2(bare_points[0], Vector2.ZERO)
		for point: Vector2 in bare_points:
			near_body = near_body.expand(point)
		near_body = near_body.grow(PART_MARGIN)
		for id: String in _fusions():
			for tier: int in FUSION_TIERS:
				var form := _form([_fusion(id, tier, [])], plan)
				var label := "%s %s %d" % [id, plan, tier]
				var points := CreaturePainter.paint(form).all_points()
				assert_true(points.size() > bare_points.size(), label)
				var astray := Array(points).filter(
					func(point: Vector2) -> bool: return not near_body.has_point(point)
				)
				assert_eq(astray.slice(0, 3), [], label)
				view.show_form(form)
				var outside := Array(view.drawn_points()).filter(
					func(point: Vector2) -> bool: return not view_box.has_point(point)
				)
				assert_eq(outside.size(), 0, label)
	view.free()


## A species that holds both parents and the fusion draws just the fusion: the same
## picture as the fusion alone.
func test_the_parents_of_a_fusion_do_not_draw() -> void:
	for id: String in _fusions():
		var from: Array = _fusions()[id]
		var first := _part(from[0][0])
		var second := _part(from[1][0])
		var fusion := _fusion(id, 4, [first["id"], second["id"]])
		var held := CreaturePainter.paint(_form([first, second, fusion], "walker")).all_points()
		var alone := CreaturePainter.paint(_form([fusion], "walker")).all_points()
		assert_eq(held, alone, id)


## Another trait with the part of the first parent draws neither: the fusion has its place.
func test_a_fusion_draws_instead_of_another_trait_with_its_first_parent_part() -> void:
	var other_shell := _part("shell")
	other_shell["id"] = "made_up_other_shell"
	other_shell["tier"] = 3
	var sunshell := _fusion("sunshell", 4, ["made_up_shell", "made_up_sun_skin"])
	var both := CreaturePainter.paint(_form([other_shell, sunshell], "walker")).all_points()
	var alone := CreaturePainter.paint(_form([sunshell], "walker")).all_points()
	assert_eq(both, alone)


func test_a_fusion_draws_unlike_its_first_parent() -> void:
	for plan: String in CreatureForm.PLANS:
		for id: String in _fusions():
			var first := _part(_fusions()[id][0][0])
			first["tier"] = 4
			var parent := CreaturePainter.paint(_form([first], plan)).all_points()
			var fused := CreaturePainter.paint(_form([_fusion(id, 4, [])], plan)).all_points()
			assert_true(parent != fused, "%s %s" % [id, plan])


func test_tier_five_is_drawn_unlike_tier_four() -> void:
	for plan: String in CreatureForm.PLANS:
		for id: String in _fusions():
			var low := CreaturePainter.paint(_form([_fusion(id, 4, [])], plan)).all_points()
			var high := CreaturePainter.paint(_form([_fusion(id, 5, [])], plan)).all_points()
			assert_true(low != high, "%s %s" % [id, plan])


## Skyhunter takes the eyes of a species that had no others, which keeps one small eye.
func test_a_fusion_that_took_the_last_eyes_leaves_a_small_eye() -> void:
	var wings := _part("wings")
	var eyes := _part("eyes")
	eyes["material"] = "made_up_eye_tone"
	var skyhunter := _fusion("skyhunter", 4, [wings["id"], eyes["id"]])
	var drawn := _drawn([wings, eyes, skyhunter])
	var small := drawn.filter(func(part: Dictionary) -> bool: return part.get("small_eye", false))
	assert_eq(small.size(), 1)
	assert_eq(small[0]["part"], "eyes")
	assert_eq(small[0]["material"], eyes["material"])
	assert_true(not drawn.any(func(part: Dictionary) -> bool: return part["id"] == eyes["id"]))
	var other_eyes := _part("night_eyes")
	drawn = _drawn([wings, eyes, other_eyes, skyhunter])
	assert_true(not drawn.any(func(part: Dictionary) -> bool: return part.get("small_eye", false)))


## A fusion takes the place of its first parent.
func test_a_fusion_takes_the_place_of_its_first_parent() -> void:
	var drawn := _drawn([_fusion("shockjaw", 4, [])])
	assert_eq(drawn[0]["base"], "jaws")
	var places := CreaturePainter.places_of(_form([], "walker"))
	var arranged := BodyParts.arranged(drawn, places)
	assert_eq(arranged.size(), 1)
	assert_eq(arranged[0]["places"], BodyParts.arranged([_part("jaws")], places)[0]["places"])


## Neither a fusion with a Metabolism parent nor that parent counts toward the lead.
func test_a_metabolism_fusion_and_its_parent_never_lead() -> void:
	var roots := _part("roots")
	var bladder := _part("gas_bladder")
	var rootweb := _fusion("rootweb", 5, [roots["id"], "made_up_tremor_pads"])
	var painter := CreaturePainter.new(_form([bladder, roots, rootweb], "walker"))
	assert_eq(painter._lead.get("part", ""), "gas_bladder")


func _drawn(parts: Array[Dictionary]) -> Array[Dictionary]:
	return CreaturePainter.new(_form(parts, "walker"))._drawn_parts()


func _form(parts: Array[Dictionary], plan: String) -> RefCounted:
	var planet := PlanetGenerator.generate(SEED, true)
	return CreatureForm.of(SEED, planet, parts).on_plan(plan, false)


func _part(id: String) -> Dictionary:
	return {"id": "made_up_" + id, "kind": _kind_of(id), "tier": 2, "part": id, "material": "frost"}


func _fusion(id: String, tier: int, after: Array) -> Dictionary:
	return {
		"id": "made_up_" + id,
		"kind": _kind_of(_fusions()[id][0][0]),
		"tier": tier,
		"part": id,
		"material": "frost",
		"fusion": true,
		"after": after,
	}


func _kind_of(part: String) -> String:
	if BodyParts.drawers().has(part):
		return "body"
	if MetabolismParts.drawers().has(part):
		return MetabolismParts.KIND
	return "sense"


## Fusion id → its "from".
func _fusions() -> Dictionary:
	if _from.is_empty():
		var words: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/trait_words.json")
		)
		for fusion: Dictionary in words["fusions"]:
			_from[fusion["id"]] = fusion["from"]
	return _from
