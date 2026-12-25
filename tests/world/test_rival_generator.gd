extends "res://tests/test_case.gd"

const RivalGenerator := preload("res://src/world/rival_generator.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")

## Each seed makes a 2,560-hex map, so the seeds are few.
const LAST_SEED := 40


func test_every_seed_has_a_rival_away_from_the_first_region() -> void:
	for seed_value: int in range(1, LAST_SEED + 1):
		var world := _world(seed_value)
		var rivals: Array[Dictionary] = _rivals(seed_value, world)
		var label := "seed %d" % seed_value
		assert_true(
			(
				rivals.size() >= RivalGenerator.MIN_RIVALS
				and rivals.size() <= RivalGenerator.MAX_RIVALS
			),
			"%s: %d rivals" % [label, rivals.size()]
		)
		var start: int = world["start"]
		var near: Array = world["map"].regions[start]["neighbors"]
		for rival: Dictionary in rivals:
			var home: int = rival["home"]
			assert_true(home != start and not near.has(home), "%s: home %d" % [label, home])
			assert_eq(rival["populations"], {home: RivalGenerator.START_POPULATION}, label)


func test_rivals_start_at_least_min_home_steps_away_on_the_full_map() -> void:
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	for seed_value: int in [16, 21, 42]:
		var world := _world(seed_value)
		for rival: Dictionary in _rivals(seed_value, world):
			var steps := _steps(world["map"], world["start"], rival["home"])
			assert_true(
				steps >= RivalGenerator.MIN_HOME_STEPS,
				"seed %d: home %d is %d steps away" % [seed_value, rival["home"], steps]
			)
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)


func test_the_full_map_gets_four_to_eight_rivals_and_a_test_map_one_to_three() -> void:
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	for seed_value: int in [1, 2, 3]:
		var count := _rivals(seed_value, _world(seed_value)).size()
		assert_true(count >= 4 and count <= 8, "seed %d: %d rivals" % [seed_value, count])
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	for seed_value: int in [1, 2, 3]:
		var count := _rivals(seed_value, _world(seed_value)).size()
		assert_true(count >= 1 and count <= 3, "test map, seed %d: %d rivals" % [seed_value, count])


func test_rivals_have_names_of_their_own_and_room_to_spread_at_home() -> void:
	for seed_value: int in range(1, 21):
		var world := _world(seed_value)
		var map: RefCounted = world["map"]
		var names := {}
		for rival: Dictionary in _rivals(seed_value, world):
			assert_true(not rival["name"].is_empty())
			names[rival["name"]] = true
			assert_true(not rival.has("traits"), "RivalTrees.begin() gives the traits")
			var home: Dictionary = map.regions[rival["home"]]
			var roomy: bool = home["neighbors"].any(
				func(other: int) -> bool: return map.regions[other]["biome"] == home["biome"]
			)
			assert_true(
				roomy, "seed %d: a neighbor of home %d shares its biome" % [seed_value, home["id"]]
			)
		assert_eq(names.size(), _rivals(seed_value, world).size(), "names differ")


func test_same_seed_gives_same_rivals() -> void:
	for seed_value: int in [3, 42, 177]:
		var world := _world(seed_value)
		assert_eq(_rivals(seed_value, world), _rivals(seed_value, _world(seed_value)))


func _rivals(seed_value: int, world: Dictionary) -> Array[Dictionary]:
	return RivalGenerator.generate(seed_value, world["map"], world["start"])


func _steps(map: RefCounted, from: int, to: int) -> int:
	var steps := {from: 0}
	var queue: Array[int] = [from]
	var index := 0
	while not steps.has(to):
		for other: int in map.regions[queue[index]]["neighbors"]:
			if not steps.has(other):
				steps[other] = steps[queue[index]] + 1
				queue.append(other)
		index += 1
	return steps[to]


func _world(seed_value: int) -> Dictionary:
	var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
	var map := RegionMap.generate(seed_value, planet)
	return {"map": map, "start": ThreeTreeGame.start_region(seed_value, map)}
