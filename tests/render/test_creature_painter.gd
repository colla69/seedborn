extends "res://tests/test_case.gd"

const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePainter := preload("res://src/render/creature_painter.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED := 42
const BODY := {"id": "made_up_fins", "kind": "body", "tier": 1, "part": "fins", "material": "frost"}
const VIEW_SIZE := Vector2(720, 420)


## The drop of every plan and every bare plan, at both ends of the proportions.
func test_every_drawn_point_lies_inside_the_view() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	tree.root.add_child(view)
	for form: RefCounted in _forms():
		view.show_form(form)
		var label := "%s %s %d" % [form.plan, "drop" if form.is_drop else "body", form.thickness]
		var points := view.drawn_points()
		assert_true(points.size() > 100, label)
		var outside := Array(points).filter(
			func(point: Vector2) -> bool: return not Rect2(Vector2.ZERO, VIEW_SIZE).has_point(point)
		)
		assert_eq(outside, [], label)
	view.free()


func test_thirty_frames_of_motion_draw_the_shapes_once() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	view.show_form(CreatureForm.of(SEED, PlanetGenerator.generate(SEED, true), []))
	tree.root.add_child(view)
	var start: Vector2 = view.layers()[1].scale
	for frame: int in 30:
		await tree.process_frame
	assert_true(view.layers()[1].scale != start, "the drop moved")
	for layer: CreatureView.Layer in view.layers():
		assert_eq(layer.draws, 1, layer.name)
	view.free()


func test_every_plan_gives_every_place() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	for plan: String in CreatureForm.PLANS:
		for eyes: String in CreatureForm.EYES:
			var form: RefCounted = CreatureForm.of(SEED, planet, [BODY]).on_plan(plan, false)
			form.eyes = eyes
			var places := CreaturePainter.places_of(form)
			for place: String in CreaturePainter.PLACES:
				assert_true(not (places[place] as Array).is_empty(), "%s %s" % [plan, place])
			var big_eye: float = places["eyes"][0]["size"]
			if eyes == "one_big":
				assert_eq(places["eyes"].size(), 1, plan)
			elif eyes == "many_small":
				assert_true(places["eyes"].size() >= 3, plan)
				assert_true(big_eye < 10.0, plan)


## The bare body is the trunk and a mouth; a part with no drawer adds nothing.
func test_a_part_with_no_drawer_draws_nothing() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var bare := CreaturePainter.paint(CreatureForm.of(SEED, planet, [BODY]))
	var unknown := BODY.merged({"id": "made_up_other", "part": "no_such_part"}, true)
	var with_unknown := CreaturePainter.paint(CreatureForm.of(SEED, planet, [BODY, unknown]))
	assert_eq(with_unknown.all_points().size(), bare.all_points().size())


## The drop and the body draw their own shapes, and a bell's ground is water.
func test_a_drop_and_a_body_draw_differently() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var form := CreatureForm.of(SEED, planet, [BODY])
	var drop := CreaturePainter.paint(form.on_plan("walker", true))
	var body := CreaturePainter.paint(form.on_plan("walker", false))
	assert_true(drop.body.points != body.body.points, "body")
	var bell := CreaturePainter.paint(form.on_plan("bell", false))
	assert_true(bell.ground.colors[0] != body.ground.colors[0], "water under a bell")


func _forms() -> Array[RefCounted]:
	var planet := PlanetGenerator.generate(SEED, true)
	var forms: Array[RefCounted] = []
	for proportion: int in [CreatureForm.PROPORTION_MIN, CreatureForm.PROPORTION_MAX]:
		for plan: String in CreatureForm.PLANS:
			for is_drop: bool in [true, false]:
				var form: RefCounted = CreatureForm.of(SEED, planet, [BODY]).on_plan(plan, is_drop)
				form.thickness = proportion
				form.length = proportion
				forms.append(form)
	return forms
