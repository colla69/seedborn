extends "res://tests/test_case.gd"

const BodyParts := preload("res://src/render/creature_body_parts.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePainter := preload("res://src/render/creature_painter.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED := 42
const VIEW_SIZE := Vector2(720, 420)
const TIERS: Array[int] = [1, 2, 3, 4, 5]
## How far a part may reach past the bare body, in the painter's space: a third of its width.
const PART_MARGIN := CreaturePainter.WIDTH / 3.0


func test_every_body_part_has_a_drawer_and_a_place() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/trait_words.json")
	)
	var ids: Array = words["parts"]["body"].map(func(part: Dictionary) -> String: return part["id"])
	assert_eq(ids.size(), 30)
	var drawers := BodyParts.drawers()
	for id: String in ids:
		assert_true(drawers.has(id), "%s has no drawer" % id)
		assert_true(CreaturePainter.PLACES.has(BodyParts.PLACE_OF.get(id, "")), id)
	assert_eq(drawers.size(), ids.size())


## Every part on every plan at every tier adds shapes, all inside the view.
func test_every_part_draws_inside_the_view_on_every_plan_and_tier() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	tree.root.add_child(view)
	var view_box := Rect2(Vector2.ZERO, VIEW_SIZE)
	for plan: String in CreatureForm.PLANS:
		var bare_points := CreaturePainter.paint(_form("no_such_part", 1, plan)).all_points()
		var bare := bare_points.size()
		var near_body := Rect2(bare_points[0], Vector2.ZERO)
		for point: Vector2 in bare_points:
			near_body = near_body.expand(point)
		near_body = near_body.grow(PART_MARGIN)
		for id: String in BodyParts.drawers():
			for tier: int in TIERS:
				var form := _form(id, tier, plan)
				var label := "%s %s %d" % [id, plan, tier]
				var points := CreaturePainter.paint(form).all_points()
				assert_true(points.size() > bare, label)
				# The view fits any picture, so a part must also stay near the body it grows on.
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


func test_tier_five_is_drawn_unlike_tier_one() -> void:
	for plan: String in CreatureForm.PLANS:
		for id: String in BodyParts.drawers():
			var low := CreaturePainter.paint(_form(id, 1, plan)).all_points()
			var high := CreaturePainter.paint(_form(id, 5, plan)).all_points()
			assert_true(low != high, "%s %s" % [id, plan])


func test_the_same_form_draws_the_same_shapes() -> void:
	for id: String in BodyParts.drawers():
		var form := _form(id, 3, "walker")
		assert_eq(
			CreaturePainter.paint(form).all_points(), CreaturePainter.paint(form).all_points(), id
		)


## The highest tier carries the body; the others take one front pair each, no two at one
## spot, and a part with no pair left is not drawn.
func test_limbs_sharing_the_legs_take_their_own_spots() -> void:
	for plan: String in CreatureForm.PLANS:
		var places := CreaturePainter.places_of(_form("legs", 1, plan))
		var parts: Array[Dictionary] = [
			_part("claws", 1),
			_part("legs", 4),
			_part("arms", 2),
			_part("hooks", 3),
			_part("fins", 2)
		]
		parts.append(_part("stilts", 1))
		var arranged := BodyParts.arranged(parts, places)
		var limbs := arranged.filter(
			func(entry: Dictionary) -> bool:
				return BodyParts.PLACE_OF[entry["part"]["part"]] == "legs"
		)
		var order := limbs.map(func(entry: Dictionary) -> String: return entry["part"]["part"])
		# At a tie the part unlocked later ranks first, so stilts goes before claws.
		assert_eq(order, ["legs", "hooks", "arms", "stilts"], plan)
		assert_eq(limbs[0]["places"]["legs"], places["legs"], plan)
		var seen: Array[Vector2] = []
		for entry: Dictionary in limbs:
			for spot: Dictionary in entry["places"]["legs"]:
				assert_true(not seen.has(spot["at"]), "%s %s" % [plan, entry["part"]["part"]])
				seen.append(spot["at"])


func test_a_part_held_twice_draws_only_its_higher_tier() -> void:
	var places := CreaturePainter.places_of(_form("legs", 1, "walker"))
	var parts: Array[Dictionary] = [_part("fins", 4), _part("fins", 2), _part("shell", 1)]
	var arranged := BodyParts.arranged(parts, places)
	assert_eq(arranged.size(), 2)
	var fins := arranged.filter(
		func(entry: Dictionary) -> bool: return entry["part"]["part"] == "fins"
	)
	assert_eq(fins.size(), 1)
	assert_eq(fins[0]["part"]["tier"], 4)


## Wings lift the front half of a coil off the ground, and bend no other plan.
func test_wings_lift_only_a_coil() -> void:
	var coil_wings := CreaturePainter.paint(_form("wings", 1, "coil"))
	var coil_shell := CreaturePainter.paint(_form("shell", 1, "coil"))
	assert_true(coil_wings.core_pivot.y < coil_shell.core_pivot.y - 10.0, "coil")
	for plan: String in ["walker", "star", "bell"]:
		var wings := CreaturePainter.paint(_form("wings", 1, plan))
		var shell := CreaturePainter.paint(_form("shell", 1, plan))
		assert_eq(wings.core_pivot, shell.core_pivot, plan)


func test_giant_growth_draws_a_quarter_larger() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var normal := CreaturePainter.paint(CreatureForm.of(SEED, planet, [_part("hide", 1)]))
	var giant := CreaturePainter.paint(CreatureForm.of(SEED, planet, [_trait("giant_growth")]))
	var normal_reach := normal.core_pivot.distance_to(normal.body_pivot)
	var giant_reach := giant.core_pivot.distance_to(giant.body_pivot)
	assert_true(
		is_equal_approx(giant_reach, normal_reach * 1.25), "%f %f" % [giant_reach, normal_reach]
	)


func _form(id: String, tier: int, plan: String) -> RefCounted:
	var planet := PlanetGenerator.generate(SEED, true)
	return CreatureForm.of(SEED, planet, [_part(id, tier)]).on_plan(plan, false)


func _part(id: String, tier: int) -> Dictionary:
	return {"id": "made_up_" + id, "kind": "body", "tier": tier, "part": id, "material": "frost"}


func _trait(id: String) -> Dictionary:
	return {"id": id, "kind": "body", "tier": 1}
