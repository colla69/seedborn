extends "res://tests/test_case.gd"

const EventSchedule := preload("res://src/world/event_schedule.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

const SEED_COUNT := 200
const TURNS := 60


func test_same_seed_gives_same_schedule() -> void:
	var planet := PlanetGenerator.generate(42, false)
	var map := RegionMap.generate(42, planet)
	assert_eq(
		EventSchedule.schedule(42, planet, map, TURNS),
		EventSchedule.schedule(42, planet, map, TURNS)
	)


func test_schedules_depend_on_the_seed() -> void:
	var planet := PlanetGenerator.generate(1, true)
	var map := RegionMap.generate(1, planet)
	var seen := {}
	for world_seed: int in 20:
		seen[str(EventSchedule.schedule(world_seed, planet, map, TURNS))] = true
	assert_true(seen.size() > 1, "20 seeds gave one schedule")


func test_a_longer_schedule_starts_with_the_shorter_one() -> void:
	var planet := PlanetGenerator.generate(7, false)
	var map := RegionMap.generate(7, planet)
	var short := EventSchedule.schedule(7, planet, map, 30)
	var long := EventSchedule.schedule(7, planet, map, TURNS)
	assert_eq(long.slice(0, short.size()), short)


func test_every_schedule_follows_the_rules() -> void:
	var by_id := {}
	for event: Dictionary in EventCatalog.load_file(EventCatalog.DEFAULT_PATH).events:
		by_id[event["id"]] = event
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var map := RegionMap.generate(world_seed, planet)
			var label := "seed %d mild %s" % [world_seed, mild]
			var regional := 0
			var global := 0
			for entry: Dictionary in EventSchedule.schedule(world_seed, planet, map, TURNS):
				var event: Dictionary = by_id[entry["event_id"]]
				var at := "%s: %s" % [label, entry]
				assert_true(Conditions.meets(planet.to_dict(), event["requires"]), at)
				assert_true(entry["start_turn"] >= 4 and entry["start_turn"] <= TURNS, at)
				assert_eq(entry["end_turn"], entry["start_turn"] + int(event["duration"]) - 1, at)
				if event["scope"] == EventCatalog.GLOBAL:
					global += 1
					assert_eq(entry["regions"].size(), map.regions.size(), at)
				else:
					regional += 1
					_check_regional(entry["regions"], event, map, at)
			assert_true(regional >= 8, "%s: %d regional events" % [label, regional])
			assert_true(global >= 1, "%s: no global event" % label)


func _check_regional(regions: Array[int], event: Dictionary, map: RefCounted, at: String) -> void:
	var size := regions.size()
	assert_true(size >= int(event["size"]["min"]) and size <= int(event["size"]["max"]), at)
	for id: int in regions:
		if event.has("biomes"):
			assert_true(event["biomes"].has(map.regions[id]["biome"]), at)
	var reached: Array[int] = [regions[0]]
	var index := 0
	while index < reached.size():
		for other: int in map.regions[reached[index]]["neighbors"]:
			if regions.has(other) and not reached.has(other):
				reached.append(other)
		index += 1
	assert_eq(reached.size(), regions.size(), "%s: regions are not connected" % at)
