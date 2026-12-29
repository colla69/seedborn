extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const Planet := preload("res://src/world/planet.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")
const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")
const CreaturePlaces := preload("res://src/render/creature_places.gd")
const VolumeSenses := preload("res://src/render/volume_senses.gd")
## How far back a coil's tip reaches: only its plain tail reaches further.
const COIL_TAIL_TIP_X := -1.65

const PAINT := {
	"skin": Color(0.5, 0.6, 0.4),
	"belly": Color(0.8, 0.8, 0.7),
	"dark": Color(0.2, 0.25, 0.2),
	"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)],
}
## The traits of the parts of the animal that have a drawing, and are no path trait.
const DRAWN_PART_TRAITS: Array[String] = [
	"woolly_coat",
	"ever_fur",
	"spiked_shell",
	"mirror_hide",
	"long_neck",
	"neck_frill",
	"fat_tail",
	"twin_tails",
	"store_tail",
	"gills",
]


## The helpers are static, since test_part_trait_looks.gd uses them too.
static func _look(plan: String, traits: Array) -> Dictionary:
	return {"plan": plan, "traits": traits, "thickness": 100, "length": 100, "eyes": "pair"}


static func _build(plan: String, traits: Array) -> Dictionary:
	return CreatureBuild.build(_look(plan, traits), PAINT)


static func _all_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in PartTraits.all():
		ids.append(entry["id"])
	for entry: Dictionary in ThreeTrees.answers():
		ids.append(entry["id"])
	return ids


static func _is_finite(creature: Dictionary) -> bool:
	for row: Array in creature["primitives"]:
		for value: float in row:
			if is_nan(value) or is_inf(value):
				return false
	for value: float in creature["features"]:
		if is_nan(value) or is_inf(value):
			return false
	var camera: Vector3 = creature["camera"]
	return camera.is_finite()


static func _differs(a: Dictionary, b: Dictionary) -> bool:
	return a["primitives"] != b["primitives"] or a["features"] != b["features"]


func test_every_trait_and_answer_changes_every_plan() -> void:
	var ids := _all_ids()
	assert_eq(ids.size(), PartTraits.all().size() + ThreeTrees.answers().size(), "every trait")
	var unchanged: Array[String] = []
	var broken: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for id: String in ids:
			# Strong Legs is the first Body trait: without it the creature is the drop.
			var base: Array = [] if id == "strong_legs" else ["strong_legs"]
			var with_it := _build_in_game(plan, base + [id])
			if not _differs_in_game(with_it, _build_in_game(plan, base)):
				unchanged.append(plan + "/" + id)
			if not _is_finite(with_it):
				broken.append(plan + "/" + id)
	assert_eq(unchanged, [] as Array[String], "every trait changes the drawing")
	assert_eq(broken, [] as Array[String], "no NaN or infinite value")


## A look as a game makes it: the last limb trait of traits on the front and the back limbs.
static func _build_in_game(plan: String, traits: Array) -> Dictionary:
	var look := _look(plan, traits)
	var limb := ""
	for id: String in traits:
		if PartTraits.is_limb(id):
			limb = id
	look[CreatureBuild.LIMBS] = {"front": limb, "back": limb}
	return CreatureBuild.build(look, PAINT)


## Whether a and b differ in their shapes or in the energy the shader paints.
static func _differs_in_game(a: Dictionary, b: Dictionary) -> bool:
	return _differs(a, b) or a["energy"] != b["energy"]


func test_the_same_look_gives_the_same_list() -> void:
	var traits := ["strong_legs", "knuckle_walk", "big_eyes", "hard_shell", "sun_skin"]
	assert_eq(_build("walker", traits)["primitives"], _build("walker", traits)["primitives"])


func test_groups_with_different_answers_differ() -> void:
	var shelled := _build("star", ["strong_legs", "big_eyes", "hard_shell"])
	var plated := _build("star", ["strong_legs", "big_eyes", "dust_plates"])
	assert_true(_differs(shelled, plated))


func test_without_a_body_trait_it_is_the_drop() -> void:
	var drop := _build("walker", [])
	assert_eq(_build("coil", ["big_eyes", "sun_skin"])["primitives"], drop["primitives"])
	assert_eq(drop["name"], "drop")


func test_seed_proportions_change_the_body() -> void:
	var look := _look("walker", ["strong_legs"])
	var normal := CreatureBuild.build(look, PAINT)
	look["length"] = 120
	var long := CreatureBuild.build(look, PAINT)
	look["length"] = 100
	look["thickness"] = 80
	var thin := CreatureBuild.build(look, PAINT)
	assert_true(normal["primitives"] != long["primitives"])
	assert_true(normal["primitives"] != thin["primitives"])


func test_a_sense_that_does_not_see_gives_no_eye() -> void:
	var plain := _build("walker", ["strong_legs"])
	var hearing := _build("walker", ["strong_legs", "big_ears"])
	var seeing := _build("walker", ["strong_legs", "big_eyes"])
	assert_eq(_wet_count(hearing), _wet_count(plain))
	assert_true(_wet_count(seeing) > _wet_count(plain))
	for id: String in ["soft_hum", "huddle_call", "shared_alarm", "joined_feelers", "one_mind"]:
		var swarm := _build("walker", ["strong_legs", id])
		assert_eq(_wet_count(swarm), _wet_count(plain), id)
	assert_eq(_wet_count(_build("walker", ["strong_legs", "warm_spots"])), _wet_count(plain))


## Fire glows in the air around it; a body without fire, light or lightning has no halo.
func test_fire_glows_and_a_plain_body_does_not() -> void:
	assert_eq(_halo_count(_build("walker", ["strong_legs"])), 0)
	for id: String in ["ember_sight", "warm_belly", "smoke_vents", "fire_glands", "fire_breath"]:
		for plan: String in ["walker", "coil", "star", "bell"]:
			assert_true(_halo_count(_build(plan, ["strong_legs", id])) > 0, "%s on %s" % [id, plan])


func _halo_count(creature: Dictionary) -> int:
	var count := 0
	for row: Array in creature["primitives"]:
		if float(row[19]) > 0.0:
			count += 1
	return count


func test_glow_gives_no_eye_and_prism_does() -> void:
	var glow: Array[String] = ["glow_spots", "lure_lamp", "light_beam", "flash_burst"]
	glow.append("light_speech")
	var prism: Array[String] = ["shaded_eyes", "prism_eyes", "bent_sight", "mirror_eyes"]
	prism.append("light_weaver")
	for plan: String in CreatureForm.PLANS:
		var plain := _wet_count(_build(plan, ["strong_legs"]))
		for i: int in glow.size():
			var lit: Array[String] = ["strong_legs"]
			lit.append_array(glow.slice(0, i + 1))
			assert_eq(_wet_count(_build(plan, lit)), plain, "%s on a %s" % [glow[i], plan])
		for i: int in prism.size():
			var seen: Array[String] = ["strong_legs"]
			seen.append_array(prism.slice(0, i + 1))
			var wet := _wet_count(_build(plan, seen))
			assert_true(wet > plain, "%s on a %s has eyes" % [prism[i], plan])


func test_prism_glints_sit_on_the_eye_for_every_eye_look() -> void:
	for plan: String in CreatureForm.PLANS:
		for eyes: String in ["pair", "one_big", "many_small"]:
			var plain_look := _look(plan, ["strong_legs"])
			plain_look["eyes"] = eyes
			var look := _look(plan, ["strong_legs", "prism_eyes"])
			look["eyes"] = eyes
			var creature := CreatureBuild.build(look, PAINT)
			var wet := _balls_of(creature, VolumeSculpt.WET)
			var lit_before := _balls_of(
				CreatureBuild.build(plain_look, PAINT), VolumeSculpt.GLOWING
			)
			var glints := _balls_of(creature, VolumeSculpt.GLOWING).filter(
				func(ball: Array) -> bool: return not lit_before.has(ball)
			)
			assert_true(glints.size() >= 3, "a %s with %s eyes has glints" % [plan, eyes])
			for glint: Array in glints:
				var on_eye := wet.any(
					func(eye: Array) -> bool:
						var gap: float = (glint[0] as Vector3).distance_to(eye[0]) - eye[1]
						return absf(gap) < glint[1]
				)
				assert_true(on_eye, "a glint sits on the eye of a %s with %s eyes" % [plan, eyes])


## The balls of one material, each as [centre, radius].
func _balls_of(creature: Dictionary, stuff: int) -> Array[Array]:
	var balls: Array[Array] = []
	for row: Array in creature["primitives"]:
		if int(row[2]) == stuff:
			balls.append([Vector3(row[4], row[5], row[6]), float(row[3])])
	return balls


## Eyes are wet: the count of primitives of the wet material.
func _wet_count(creature: Dictionary) -> int:
	var count := 0
	for row: Array in creature["primitives"]:
		if int(row[2]) == 2:
			count += 1
	return count


func _made_up_planet(liquid: String, geology: Array[String]) -> Planet:
	var planet := Planet.new()
	planet.temperature = 2
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 1
	planet.atmosphere = 2
	planet.liquid = liquid
	planet.geology = geology
	return planet


func test_colours_take_the_skin_from_the_planet_and_the_land_from_the_biome() -> void:
	var planet := _made_up_planet("water", ["iron", "carbon"] as Array[String])
	var paint := CreatureBuild.colours(planet, "plains")
	var drop := CreaturePalettes.for_drop(planet)
	assert_eq(paint["skin"], drop[CreaturePalettes.BASE])
	assert_eq(paint["belly"], drop[CreaturePalettes.LIGHT])
	assert_eq(paint["dark"], drop[CreaturePalettes.DARK])
	var tones: Array = PlanetPalettes.for_planet(planet)["plains"]
	assert_eq(paint["land"], [tones[4], tones[3], tones[2]] as Array[Color], "sky down to ground")
	var desert := CreatureBuild.colours(planet, "dust_desert")
	assert_true(desert["land"] != paint["land"], "another biome, another land")
	assert_eq(desert["skin"], paint["skin"], "the skin is the planet's in every biome")
	var other := _made_up_planet("ammonia", ["sulfur", "crystal"] as Array[String])
	assert_true(CreatureBuild.colours(other, "plains")["skin"] != paint["skin"])


func test_each_step_and_level_changes_against_the_one_before() -> void:
	var same: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for entry: Dictionary in ThreeTrees.answers():
			if int(entry["level"]) == 1:
				continue
			var first: Dictionary = ThreeTrees.answer(entry["danger"], entry["tree"], 1)
			var one := _build(plan, ["strong_legs", first["id"]])
			if not _differs(_build(plan, ["strong_legs", first["id"], entry["id"]]), one):
				same.append(plan + "/" + entry["id"])
	assert_eq(same, [] as Array[String], "each step looks different from the step before")


func test_every_trait_lies_inside_the_picture() -> void:
	var outside: Array[String] = []
	var ids := _all_ids()
	ids.append_array(DRAWN_PART_TRAITS)
	for plan: String in CreatureForm.PLANS:
		for id: String in ids:
			var base: Array = [] if id == "strong_legs" else ["strong_legs"]
			var creature := _build(plan, base + [id])
			for end: Vector3 in _ends(creature["primitives"]):
				var at := _project(end, creature["camera"])
				if absf(at.x) > 0.5 or absf(at.y) > 0.5:
					outside.append("%s/%s %s" % [plan, id, at])
					break
	assert_eq(outside, [] as Array[String], "every part lies inside the square picture")


func test_the_knee_balls_of_eight_legs_sit_on_the_legs() -> void:
	var knee := CreatureVolume.linear(VolumeSculpt.mix(PAINT["skin"], PAINT["dark"], 0.55))
	var skin := CreatureVolume.linear(PAINT["skin"])
	for plan: String in CreatureForm.PLANS:
		var rows: Array = _build(plan, ["strong_legs", "eight_legs"])["primitives"]
		var balls := 0
		for ball: Array in rows:
			if Vector3(ball[16], ball[17], ball[18]) != knee:
				continue
			balls += 1
			var centre := Vector3(ball[4], ball[5], ball[6])
			var nearest := INF
			for leg: Array in rows:
				if (
					int(leg[0]) == VolumeSculpt.CAPSULE
					and Vector3(leg[16], leg[17], leg[18]) == skin
				):
					var a := Vector3(leg[4], leg[5], leg[6])
					var b := Vector3(leg[8], leg[9], leg[10])
					var t := clampf(
						(centre - a).dot(b - a) / maxf((b - a).length_squared(), 1e-9), 0, 1
					)
					nearest = minf(nearest, centre.distance_to(a.lerp(b, t)))
			assert_true(nearest < 0.02, "%s: a knee ball %.2f off its leg" % [plan, nearest])
		assert_eq(balls, 4, plan + ": one ball on each leg")


## The ends of the primitives, on both sides, since the shader mirrors z. The scenery,
## such as the trees of Giant Body, is left out.
static func _ends(rows: Array) -> Array[Vector3]:
	var scenery: Array[Vector3] = [
		CreatureVolume.linear(VolumeLimbs.TREE_TRUNK), CreatureVolume.linear(VolumeLimbs.TREE_TOP)
	]
	var ends: Array[Vector3] = []
	for row: Array in rows:
		if scenery.has(Vector3(row[16], row[17], row[18])):
			continue
		var shape: int = row[0]
		var points: Array[Vector3] = [Vector3(row[4], row[5], row[6])]
		if shape == VolumeSculpt.CAPSULE or shape == VolumeSculpt.TRIANGLE:
			points.append(Vector3(row[8], row[9], row[10]))
		if shape == VolumeSculpt.TRIANGLE:
			points.append(Vector3(row[12], row[13], row[14]))
		for point: Vector3 in points:
			ends.append(point)
			ends.append(Vector3(point.x, point.y, -point.z))
	return ends


## Where point lands on the picture as creature_volume.gdshader casts its rays, from -0.5
## to 0.5 across and down from the middle.
static func _project(point: Vector3, camera: Vector3) -> Vector2:
	return CreaturePlaces.project(point, camera) - Vector2(0.5, 0.5)


## A head and a tail come with their traits: limbs alone give a body with limbs, and a face
## on the front of it.
func test_limbs_alone_grow_no_head_and_no_tail() -> void:
	for plan: String in ["walker", "coil"]:
		var bare := CreatureBuild.sculpted(_look(plan, ["strong_legs"]), PAINT)
		var head_drawn := _has_shape(bare.part_rows["head"], VolumeSculpt.ELLIPSOID)
		assert_true(not head_drawn, plan + ": a head")
		assert_true(_has_colour(bare.part_rows["head"], VolumeSculpt.INK), plan + ": no mouth")
		var headed := CreatureBuild.sculpted(_look(plan, ["strong_legs", "neck_frill"]), PAINT)
		assert_true(_has_shape(headed.part_rows["head"], VolumeSculpt.ELLIPSOID), plan + ": head")
		var tailed := CreatureBuild.sculpted(_look(plan, ["strong_legs", "fat_tail"]), PAINT)
		var reach := _rearmost(bare.rows) - _rearmost(tailed.rows)
		assert_true(reach > 0.3, "%s: the tail reaches %.2f behind the body" % [plan, reach])
	var walker := CreatureBuild.sculpted(_look("walker", ["strong_legs"]), PAINT)
	assert_true((walker.part_rows["tail"] as Array).is_empty(), "a walker's plain tail")
	var coil := CreatureBuild.sculpted(_look("coil", ["strong_legs"]), PAINT)
	assert_true(_rearmost(coil.part_rows["tail"]) > COIL_TAIL_TIP_X, "a coil's plain tail tip")


func test_without_a_head_big_eyes_sit_on_the_front() -> void:
	for plan: String in ["walker", "coil"]:
		var s := CreatureBuild.sculpted(_look(plan, ["strong_legs", "big_eyes"]), PAINT)
		var front := _front_ball(s)
		var r := VolumeSenses.eye_radius(s)
		for eye: Array in VolumeSenses.eye_places(s):
			var centre: Vector3 = eye[0]
			var off := absf(centre.distance_to(front[0]) - front[1])
			assert_true(off <= r, "%s: an eye %.2f off the front, radius %.2f" % [plan, off, r])


func test_a_famine_answer_draws_its_tail_without_a_tail_trait() -> void:
	var walker := CreatureBuild.sculpted(_look("walker", ["strong_legs", "fat_belt"]), PAINT)
	assert_true(not (walker.part_rows["tail"] as Array).is_empty(), "walker")
	var coil := CreatureBuild.sculpted(_look("coil", ["strong_legs", "fat_belt"]), PAINT)
	assert_true(_rearmost(coil.part_rows["tail"]) < COIL_TAIL_TIP_X, "coil")


## The drawn front that carries the face without a head, as [centre, radius]: the front end of
## a walker's trunk, or the round tip of a coil's raised front.
static func _front_ball(s: VolumeSculpt) -> Array:
	if s.is_coil:
		for row: Array in s.part_rows["head"]:
			if is_equal_approx(row[3], CreatureBuild.COIL_TIP_RADIUS):
				return [Vector3(row[4], row[5], row[6]), float(row[3])]
		return [Vector3.INF, 0.0]
	var trunk: Array = s.part_rows["trunk"][0]
	return [Vector3(trunk[8], trunk[9], trunk[10]), float(trunk[7])]


static func _has_shape(rows: Array, shape: int) -> bool:
	return rows.any(func(row: Array) -> bool: return row[0] == shape)


static func _has_colour(rows: Array, colour: Color) -> bool:
	var light := CreatureVolume.linear(colour)
	return rows.any(
		func(row: Array) -> bool: return Vector3(row[16], row[17], row[18]).is_equal_approx(light)
	)


## How far back the rows reach along x, their radius included.
static func _rearmost(rows: Array) -> float:
	var rear := INF
	for row: Array in rows:
		var shape: int = row[0]
		var radius: float = row[8] if shape == VolumeSculpt.ELLIPSOID else row[3]
		rear = minf(rear, float(row[4]) - radius)
		if shape == VolumeSculpt.CAPSULE:
			rear = minf(rear, float(row[8]) - float(row[7]))
	return rear


## Without a tail, what is drawn on the tail and the hind back holds on to the trunk: each
## primitive the trait adds touches the trunk or another one that does.
func test_without_a_tail_its_drawings_hold_on_to_the_trunk() -> void:
	var bare := CreatureBuild.sculpted(_look("walker", ["strong_legs"]), PAINT)
	var trunk: Array = bare.part_rows["trunk"][0]
	for id: String in ["lava_whale", "slag_fins", "tunnel_builder", "glass_threads"]:
		var s := CreatureBuild.sculpted(_look("walker", ["strong_legs", id]), PAINT)
		var added: Array = s.rows.filter(func(row: Array) -> bool: return not bare.rows.has(row))
		assert_true(not added.is_empty(), id + " draws")
		var held: Array = added.filter(func(row: Array) -> bool: return _gap(row, trunk) <= 0.0)
		var grew := true
		while grew:
			grew = false
			for row: Array in added:
				if (
					not held.has(row)
					and held.any(func(on: Array) -> bool: return _gap(row, on) <= 0.0)
				):
					held.append(row)
					grew = true
		assert_eq(added.size() - held.size(), 0, id + ": primitives floating off the body")


## How far apart two primitives are, measured between their points and the segments of
## capsules, less both radii. Below 0 they touch.
static func _gap(a: Array, b: Array) -> float:
	var nearest := INF
	for point: Vector3 in _row_points(a):
		for other: Vector3 in _row_points(b):
			nearest = minf(nearest, point.distance_to(other))
		if b[0] == VolumeSculpt.CAPSULE:
			var from := Vector3(b[4], b[5], b[6])
			var to := Vector3(b[8], b[9], b[10])
			nearest = minf(
				nearest, point.distance_to(Geometry3D.get_closest_point_to_segment(point, from, to))
			)
	return nearest - _row_radius(a) - _row_radius(b) - 0.01


static func _row_points(row: Array) -> Array[Vector3]:
	var points: Array[Vector3] = [Vector3(row[4], row[5], row[6])]
	if row[0] == VolumeSculpt.CAPSULE or row[0] == VolumeSculpt.TRIANGLE:
		points.append(Vector3(row[8], row[9], row[10]))
	if row[0] == VolumeSculpt.TRIANGLE:
		points.append(Vector3(row[12], row[13], row[14]))
	return points


static func _row_radius(row: Array) -> float:
	if row[0] == VolumeSculpt.ELLIPSOID or row[0] == VolumeSculpt.DOME:
		return maxf(float(row[8]), maxf(float(row[9]), float(row[10])))
	return maxf(float(row[3]), float(row[7])) if row[0] == VolumeSculpt.CAPSULE else float(row[3])
