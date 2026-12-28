extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const VolumeLimbs := preload("res://src/render/volume_limbs.gd")
const VolumeLimbEnds := preload("res://src/render/volume_limb_ends.gd")
const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const PAINT := {
	"skin": Color(0.5, 0.6, 0.4),
	"belly": Color(0.8, 0.8, 0.7),
	"dark": Color(0.2, 0.25, 0.2),
	"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)],
}
const NEW_LIMBS: Array[String] = [
	"stubby_legs",
	"wide_paddles",
	"thick_legs",
	"jumping_legs",
	"root_feet",
	"climbing_hooks",
	"gliding_folds"
]
## The limbs of the old trees that are drawn at their end too.
const OLDER_LIMBS: Array[String] = [
	"thin_legs",
	"digging_claws",
	"belly_slide",
	"stilt_legs",
	"skate_fins",
	"shard_feet",
	"branch_arms",
	"clinging_roots",
	"low_legs",
	"oil_feet",
	"sea_strider",
	"slag_fins",
	"crust_feet",
	"tunnel_builder",
	"ice_hooks",
	"snow_paddles"
]
## The fingerprint of every trait of the old trees and every answer on every plan, without
## limbs, as the code before the limbs were drawn apart built them.
const OLD_LOOKS_PRINT := 1937777175


func _look(plan: String, front: String, back: String, traits: Array = []) -> Dictionary:
	return {
		"plan": plan,
		"traits": traits,
		"limbs": {"front": front, "back": back},
		"thickness": 100,
		"length": 100,
		"eyes": "pair",
	}


func _build(plan: String, front: String, back: String) -> Dictionary:
	return CreatureBuild.build(_look(plan, front, back), PAINT)


## The other end's limb, so that the body has something to stand on.
func _other(place: String) -> Array[String]:
	if place == "front":
		return ["", "strong_legs"] as Array[String]
	return ["strong_legs", ""] as Array[String]


func test_every_pair_of_limbs_builds_and_the_front_leaves_the_back_alone() -> void:
	var broken: Array[String] = []
	var moved: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for back: String in PartTraits.ids_on_part("back") + [""]:
			var alone := CreatureBuild.sculpted(_look(plan, "", back), PAINT)
			for front: String in PartTraits.ids_on_part("front") + [""]:
				var s := CreatureBuild.sculpted(_look(plan, front, back), PAINT)
				if not _finite(s.rows):
					broken.append("%s %s/%s" % [plan, front, back])
				# Knuckle Walk lifts a walker onto its fists, and so moves its hips. A front
				# limb takes the first pair of Eight Legs, as the next test checks. A walker
				# sinks onto Stubby Legs only when nothing else stands at the other end, as
				# test_a_walker_s_stubby_legs_touch_the_ground checks.
				if (
					front != "knuckle_walk"
					and back != "eight_legs"
					and VolumeLimbEnds.sinks_on_stumps(s) == VolumeLimbEnds.sinks_on_stumps(alone)
					and s.limb_rows.get("back", []) != alone.limb_rows.get("back", [])
				):
					moved.append("%s %s/%s" % [plan, front, back])
	assert_eq(broken, [] as Array[String], "no NaN or infinite value")
	assert_eq(moved, [] as Array[String], "the back limbs stay as they are")


func test_a_front_limb_takes_the_place_of_the_first_spider_legs() -> void:
	for plan: String in CreatureForm.PLANS:
		var all_eight := CreatureBuild.sculpted(_look(plan, "", "eight_legs"), PAINT)
		var under_wings := CreatureBuild.sculpted(_look(plan, "four_wings", "eight_legs"), PAINT)
		var behind := CreatureBuild.sculpted(_look(plan, "stubby_legs", "eight_legs"), PAINT)
		var pair: int = all_eight.limb_rows["back"].size() / VolumeLimbs.SPIDER_LEGS.size()
		assert_eq(under_wings.limb_rows["back"].size(), pair * 4, plan + " wings draw elsewhere")
		assert_eq(behind.limb_rows["back"].size(), pair * 3, plan + " three pairs behind")


func test_gliding_folds_on_a_round_body_reach_only_feet_that_are_there() -> void:
	for plan: String in ["star", "bell"]:
		var over_strong := CreatureBuild.sculpted(
			_look(plan, "gliding_folds", "strong_legs"), PAINT
		)
		var over_stubby := CreatureBuild.sculpted(
			_look(plan, "gliding_folds", "stubby_legs"), PAINT
		)
		var over_none := CreatureBuild.sculpted(_look(plan, "gliding_folds", ""), PAINT)
		var webs: int = over_strong.limb_rows["front"].size()
		assert_true(over_stubby.limb_rows["front"].size() < webs, plan + " webs stop at the knees")
		assert_true(over_none.limb_rows["front"].size() > 0, plan + " folds without legs")


func test_gliding_folds_on_a_round_body_hang_from_the_back_limbs_drawn() -> void:
	for plan: String in ["star", "bell"]:
		for back: String in ["strong_legs", "stubby_legs", "jumping_legs", "thin_legs"]:
			var s := CreatureBuild.sculpted(_look(plan, "gliding_folds", back), PAINT)
			var corners: Array[Vector3] = []
			for row: Array in s.limb_rows["front"]:
				if row[0] == VolumeSculpt.TRIANGLE:
					corners.append(Vector3(row[4], row[5], row[6]))
			var behind := VolumeLimbEnds.sockets(s, "back")
			for i: int in behind.size() - 1:
				var hip: Vector3 = behind[i]["hip"]
				assert_true(_near_any(hip, corners), "%s %s: a web from leg %d" % [plan, back, i])
			var front_hip: Vector3 = VolumeLimbEnds.sockets(s, "front")[0]["hip"]
			assert_true(not _near_any(front_hip, corners), "%s %s: none in front" % [plan, back])


func test_an_older_limb_at_both_ends_draws_only_its_limbs_twice() -> void:
	var doubled: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for id: String in OLDER_LIMBS:
			if PartTraits.trait_by_id(id)["parts"].size() < 2:
				continue
			var both := CreatureBuild.sculpted(_look(plan, id, id), PAINT)
			var front_only := CreatureBuild.sculpted(_look(plan, id, ""), PAINT)
			var added: int = both.rows.size() - front_only.rows.size()
			if added != both.limb_rows["back"].size() or added == 0:
				doubled.append("%s %s: %d more" % [plan, id, added])
	assert_eq(doubled, [] as Array[String], "a mark that is not a limb is drawn once")


func test_an_older_limb_apart_is_drawn_only_at_its_end() -> void:
	var extra: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		# A look without any limb grows no body, so the body to compare with stands on Strong Legs.
		var body := _rows_beside_limbs(
			CreatureBuild.sculpted(_look(plan, "", "strong_legs"), PAINT)
		)
		for id: String in OLDER_LIMBS:
			for place: String in PartTraits.trait_by_id(id)["parts"]:
				var front := id if place == "front" else ""
				var back := id if place == "back" else ""
				var s := CreatureBuild.sculpted(_look(plan, front, back), PAINT)
				var added := _rows_beside_limbs(s) - body
				if added != 0:
					extra.append("%s %s/%s: %d rows beside its limb" % [plan, place, id, added])
	assert_eq(extra, [] as Array[String], "the old drawers draw nothing over limbs apart")


func test_a_walker_s_stubby_legs_touch_the_ground() -> void:
	for ends: Array[String] in [
		["stubby_legs", "stubby_legs"] as Array[String],
		["stubby_legs", ""] as Array[String],
		["", "stubby_legs"] as Array[String],
		["stubby_legs", "strong_legs"] as Array[String],
		["thick_legs", "stubby_legs"] as Array[String],
		["jumping_legs", "stubby_legs"] as Array[String],
	]:
		var s := CreatureBuild.sculpted(_look("walker", ends[0], ends[1]), PAINT)
		var alone := ends.all(func(id: String) -> bool: return id == "stubby_legs" or id == "")
		assert_eq(s.lift < 0.0, alone, "%s: the body sinks only on stumps alone" % [ends])
		for place: String in PartTraits.LIMB_PARTS:
			if s.get(place) == "stubby_legs":
				var lowest := _lowest(s.limb_rows[place])
				assert_true(absf(lowest) < 0.03, "%s %s stands at %.3f" % [ends, place, lowest])


func test_a_look_without_limbs_builds_the_same_parts_as_before() -> void:
	assert_eq(_old_looks_print(), OLD_LOOKS_PRINT)


func test_each_limb_changes_the_drawing_at_its_place_on_every_plan() -> void:
	var unchanged: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for place: String in PartTraits.LIMB_PARTS:
			var other := _other(place)
			for id: String in PartTraits.ids_on_part(place):
				var ends := other.duplicate()
				ends[0 if place == "front" else 1] = id
				var with_it := _build(plan, ends[0], ends[1])
				if with_it["primitives"] == _build(plan, other[0], other[1])["primitives"]:
					unchanged.append("%s %s/%s" % [plan, place, id])
	assert_eq(unchanged, [] as Array[String], "every limb is drawn at its place")


func test_no_two_limbs_on_one_place_build_the_same_parts() -> void:
	var alike: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for place: String in PartTraits.LIMB_PARTS:
			var other := _other(place)
			var seen := {}
			for id: String in PartTraits.ids_on_part(place):
				var ends := other.duplicate()
				ends[0 if place == "front" else 1] = id
				var rows: Array = _build(plan, ends[0], ends[1])["primitives"]
				var key := str(rows).hash()
				if seen.has(key):
					alike.append("%s %s: %s and %s" % [plan, place, seen[key], id])
				seen[key] = id
	assert_eq(alike, [] as Array[String], "each limb looks like itself")


func test_the_new_limbs_lie_inside_the_picture() -> void:
	var outside: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for id: String in NEW_LIMBS + OLDER_LIMBS:
			for place: String in PartTraits.trait_by_id(id)["parts"]:
				var front := id if place == "front" else "strong_legs"
				var back := id if place == "back" else "strong_legs"
				var creature := _build(plan, front, back)
				for end: Vector3 in _ends(creature["primitives"]):
					var at := _project(end, creature["camera"])
					if absf(at.x) > 0.5 or absf(at.y) > 0.5:
						outside.append("%s %s/%s %s" % [plan, place, id, at])
						break
	assert_eq(outside, [] as Array[String], "every limb lies inside the square picture")


func test_the_creature_stands_up_by_its_limbs() -> void:
	var rises: Array[int] = []
	for ends: Array[String] in [
		["strong_legs", "strong_legs"] as Array[String],
		["knuckle_walk", "strong_legs"] as Array[String],
		["knuckle_walk", "upright_walk"] as Array[String],
		["tool_hands", "upright_walk"] as Array[String],
		["tool_hands", "strong_legs"] as Array[String],
	]:
		rises.append(CreatureBuild.read(_look("walker", ends[0], ends[1])).rise)
	assert_eq(rises, [0, 1, 2, 3, 0] as Array[int])
	for plan: String in CreatureForm.PLANS:
		var hands: Variant = _build(plan, "tool_hands", "strong_legs")["primitives"]
		assert_true(hands != _build(plan, "", "strong_legs")["primitives"], plan + " has hands")


func test_only_the_limbs_draw_limbs() -> void:
	var s := CreatureBuild.read(_look("walker", "", "strong_legs", ["pincers", "big_eyes"]))
	assert_true(not s.has("pincers"), "a limb in the traits does not draw")
	assert_true(s.has("big_eyes"))
	assert_true(s.has("strong_legs"))


func test_a_trait_of_the_part_trees_is_read_and_an_unknown_one_skipped() -> void:
	var s := CreatureBuild.read({"traits": ["stubby_legs", "no_such_trait"]})
	assert_true(s.has("stubby_legs"))
	assert_true(not s.has("no_such_trait"))
	assert_eq(s.plan, "walker", "a Body trait of the part trees grows a body")
	var bare := CreatureBuild.read(_look("coil", "no_such_trait", ""))
	assert_eq(bare.front, "")
	assert_eq(bare.plan, "drop")


func test_fourteen_parts_at_once_fit_into_the_shader() -> void:
	for plan: String in CreatureForm.PLANS:
		var look := _look(plan, "", "")
		for part: String in _parts():
			var biggest := ""
			var most := -1
			for id: String in PartTraits.ids_on_part(part):
				var count: int = (
					CreatureBuild.build(_with(plan, part, id), PAINT)["primitives"].size()
				)
				if count > most:
					most = count
					biggest = id
			if PartTraits.LIMB_PARTS.has(part):
				look["limbs"][part] = biggest
			else:
				look["traits"].append(biggest)
		var rows: Array = CreatureBuild.build(look, PAINT)["primitives"]
		assert_true(
			rows.size() <= CreatureVolume.MOST_PRIMITIVES,
			"%s holds %d primitives" % [plan, rows.size()]
		)


func _with(plan: String, part: String, id: String) -> Dictionary:
	if part == "front":
		return _look(plan, id, "strong_legs")
	if part == "back":
		return _look(plan, "", id)
	return _look(plan, "", "strong_legs", [id])


func _parts() -> Array[String]:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PartTraits.PATH))
	var parts: Array[String] = []
	for tree: Dictionary in (data as Dictionary)["parts"]:
		for part: Dictionary in tree["parts"]:
			parts.append(part["id"])
	return parts


func _old_looks_print() -> int:
	var ids: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for entry: Dictionary in path["traits"]:
				ids.append(entry["id"])
	for entry: Dictionary in ThreeTrees.answers():
		ids.append(entry["id"])
	var text := PackedStringArray()
	for plan: String in CreatureForm.PLANS:
		for id: String in ids:
			var look := {"plan": plan, "traits": ["strong_legs", id], "eyes": "pair"}
			var creature := CreatureBuild.build(look, PAINT)
			for row: Array in creature["primitives"]:
				for value: float in row:
					text.append("%.3f" % value)
			text.append(str(creature["camera"].snapped(Vector3.ONE * 0.001)))
	return "|".join(text).hash()


## How many rows the sculpt drew that neither end of the limbs nor add_once() drew.
func _rows_beside_limbs(s: VolumeSculpt) -> int:
	var limbs: int = 0
	for key: String in ["front", "back", "once"]:
		limbs += s.limb_rows[key].size()
	return s.rows.size() - limbs


func _near_any(point: Vector3, among: Array[Vector3]) -> bool:
	return among.any(func(other: Vector3) -> bool: return other.distance_to(point) < 0.001)


## The lowest point of the rows, as far down as each shape reaches.
func _lowest(rows: Array) -> float:
	var lowest := INF
	for row: Array in rows:
		var shape: int = row[0]
		if shape == VolumeSculpt.ELLIPSOID:
			lowest = minf(lowest, row[5] - row[9])
		elif shape == VolumeSculpt.CAPSULE:
			lowest = minf(lowest, minf(row[5] - row[3], row[9] - row[7]))
	return lowest


func _finite(rows: Array) -> bool:
	for row: Array in rows:
		for value: float in row:
			if is_nan(value) or is_inf(value):
				return false
	return true


## The ends of the primitives, on both sides, since the shader mirrors z.
func _ends(rows: Array) -> Array[Vector3]:
	var ends: Array[Vector3] = []
	for row: Array in rows:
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


## Where point lands on the picture as creature_volume.gdshader casts its rays.
func _project(point: Vector3, camera: Vector3) -> Vector2:
	var view := Vector3(0.62, 0.2, 1.0).normalized()
	var across := Vector3.UP.cross(view).normalized()
	var up := view.cross(across)
	var p := point - Vector3(camera.x, camera.y, 0.0)
	var spread := camera.z * 1.35 * (7.0 - p.dot(view)) / 7.0
	return Vector2(p.dot(across), p.dot(up)) / spread
