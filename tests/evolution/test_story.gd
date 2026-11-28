extends "res://tests/test_case.gd"

const Story := preload("res://src/evolution/story.gd")

const SEED_COUNT := 200


func test_same_seed_gives_same_story() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			assert_eq(
				Story.tell(world_seed, mild),
				Story.tell(world_seed, mild),
				"seed %d mild %s" % [world_seed, mild]
			)


func test_every_trait_line_gives_its_cause() -> void:
	for world_seed in SEED_COUNT:
		for mild: bool in [true, false]:
			var lines := Story.tell(world_seed, mild)
			var label := "seed %d mild %s" % [world_seed, mild]
			assert_eq(lines.size(), 4, label)
			assert_true(lines[0].begins_with("Planet: "), "%s: %s" % [label, lines[0]])
			for line in lines.slice(1):
				assert_true(
					line.contains("because") or line.contains("possible anywhere"),
					"%s: %s" % [label, line]
				)


func test_planet_line_names_every_dial() -> void:
	var line := Story.tell(7, false)[0]
	for dial: String in ["temperature", "light", "gravity", "radiation", "atmosphere"]:
		assert_true(line.contains("(%s " % dial), line)
	assert_true(line.contains("seas"), line)
