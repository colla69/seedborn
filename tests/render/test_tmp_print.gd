extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const PAINT := {
	"skin": Color(0.5, 0.6, 0.4),
	"belly": Color(0.8, 0.8, 0.7),
	"dark": Color(0.2, 0.25, 0.2),
	"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)],
}


func test_print() -> void:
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
	print("PRINT=", "|".join(text).hash())
