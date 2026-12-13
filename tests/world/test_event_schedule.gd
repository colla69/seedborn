extends "res://tests/test_case.gd"

const EventSchedule := preload("res://src/world/event_schedule.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

## Each seed makes a 2,560-hex map, so the seeds are few.
const SEED_COUNT := 60
const TURNS := 60
## The median share of the map a regional event hit on seeds 1–50 before the big map, as
## tools/measure_map.gd measured it (issue #351).
const SMALL_MAP_EVENT_PERCENT := 10.5


func test_same_seed_gives_same_schedule() -> void:
	var planet := PlanetGenerator.generate(42, false)
	var map := RegionMap.generate(42, planet)
	assert_eq(
		EventSchedule.schedule(42, planet, map, TURNS),
		EventSchedule.schedule(42, planet, map, TURNS)
	)


func test_a_regional_event_hits_about_the_share_it_hit_before_the_big_map() -> void:
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	for world_seed: int in [1, 2, 3]:
		var planet := PlanetGenerator.generate(world_seed, true)
		var map := RegionMap.generate(world_seed, planet)
		var hit := 0
		var count := 0
		for entry: Dictionary in EventSchedule.schedule(world_seed, planet, map, TURNS):
			if entry["regions"].size() < map.regions.size():
				hit += entry["regions"].size()
				count += 1
		var percent: float = hit * 100.0 / (count * map.regions.size())
		assert_true(
			absf(percent - SMALL_MAP_EVENT_PERCENT) <= SMALL_MAP_EVENT_PERCENT / 2,
			"seed %d: events hit %.2f%% of the map" % [world_seed, percent]
		)
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)


## A size scaled to the map once also raised the group an event needs to start in, so an
## event whose biomes lie in small groups never struck (issue #351).
func test_an_event_strikes_a_group_of_its_unscaled_minimum_size() -> void:
	var planet := PlanetGenerator.generate(42, false)
	assert_true(planet.to_dict()["atmosphere"] >= 1, "dust storms need an atmosphere")
	var map := RegionMap.generate(42, planet)
	for region: Dictionary in map.regions:
		region["biome"] = "open_sea"
	# Neighbours in one row: a group of 2, the dust storm's minimum in data/events.json.
	map.regions[0]["biome"] = "dust_desert"
	map.regions[1]["biome"] = "dust_desert"
	var storms := EventSchedule.schedule(42, planet, map, 200).filter(
		func(entry: Dictionary) -> bool: return entry["event_id"] == "dust_storm"
	)
	assert_true(not storms.is_empty(), "no dust storm on a 2-region desert")
	for entry: Dictionary in storms:
		assert_eq(entry["regions"], [0, 1])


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


func test_weight_doubles_with_each_level() -> void:
	var dials := {"radiation": 3, "temperature": 1}
	assert_eq(EventSchedule.weight({}, dials), 1)
	assert_eq(EventSchedule.weight({"weight_by": "radiation"}, dials), 8)
	assert_eq(EventSchedule.weight({"weight_by": {"dial": "temperature"}}, dials), 2)
	var low := {"weight_by": {"dial": "temperature", "low": true}}
	assert_eq(EventSchedule.weight(low, dials), 8)


func test_radiation_storms_come_more_often_under_high_radiation() -> void:
	var storms := {2: 0, 4: 0}
	var regional := {2: 0, 4: 0}
	var global_ids: Array[String] = []
	for event: Dictionary in EventCatalog.load_file(EventCatalog.DEFAULT_PATH).events:
		if event["scope"] == EventCatalog.GLOBAL:
			global_ids.append(event["id"])
	for world_seed: int in SEED_COUNT:
		for mild: bool in [true, false]:
			var planet := PlanetGenerator.generate(world_seed, mild)
			var radiation: int = planet.to_dict()["radiation"]
			if not storms.has(radiation):
				continue
			var map := RegionMap.generate(world_seed, planet)
			for entry: Dictionary in EventSchedule.schedule(world_seed, planet, map, TURNS):
				if global_ids.has(entry["event_id"]):
					continue
				regional[radiation] += 1
				if entry["event_id"] == "radiation_storm":
					storms[radiation] += 1
	assert_true(regional[2] > 0 and regional[4] > 0, "no planets with radiation 2 or 4")
	var share_high: float = float(storms[4]) / regional[4]
	var share_mid: float = float(storms[2]) / regional[2]
	assert_true(
		share_high >= 1.5 * share_mid,
		"storm share %.3f at radiation 4, %.3f at radiation 2" % [share_high, share_mid]
	)


func _check_regional(regions: Array[int], event: Dictionary, map: RefCounted, at: String) -> void:
	var size := regions.size()
	var low := int(event["size"]["min"])
	assert_true(size >= low and size <= EventSchedule.scaled_size(event, "max", map), at)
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
