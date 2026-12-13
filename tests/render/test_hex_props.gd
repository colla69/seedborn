extends "res://tests/test_case.gd"

const HexProps := preload("res://src/render/hex_props.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const Planet := preload("res://src/world/planet.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")

const SEAS: Array[String] = ["open_sea", "shallows"]
## Enough regions for every check: ids are only a seed label to props().
const SAMPLE := 200


func test_seed_42_props_stand_in_the_ring_apart() -> void:
	var planet := PlanetGenerator.generate(42, false)
	var map := RegionMap.generate(42, planet)
	var seen := 0
	for region: Dictionary in map.regions:
		if region["biome"] == "plains" and HexProps.grown(42, region["id"]):
			continue
		var props := HexProps.props(42, region["id"], region["biome"], planet)
		assert_true(props.size() <= HexProps.MAX_PROPS, "region %d" % region["id"])
		for index: int in props.size():
			var at: Vector2 = props[index]["at"]
			assert_true(at.length() >= 0.55 - 0.0001 and at.length() <= 0.8 + 0.0001, str(at))
			for other: int in range(index + 1, props.size()):
				assert_true(at.distance_to(props[other]["at"]) >= 0.25, "region %d" % region["id"])
		seen += props.size()
	assert_true(seen > 0, "seed 42 shows some props")


func test_no_sea_props_without_a_liquid() -> void:
	var planet := _planet("none", ["carbon", "iron"])
	for id: int in SAMPLE:
		for sea: String in SEAS:
			assert_eq(HexProps.props(7, id, sea, planet).size(), 0, "region %d" % id)


func test_a_methane_sea_shows_only_slicks() -> void:
	var planet := _planet("methane", ["carbon", "iron"])
	var kinds := _kinds(planet, "open_sea")
	assert_true(kinds.size() > 0, "some sea props")
	for kind: String in kinds:
		assert_eq(kind, "slick")


func test_plains_grow_only_from_the_planets_materials() -> void:
	var kinds := _kinds(_planet("water", ["iron", "sulfur"]), "plains")
	assert_true(kinds.has("spike") and (kinds.has("chimney") or kinds.has("crust")), str(kinds))
	for kind: String in kinds:
		assert_true(["spike", "chimney", "crust"].has(kind), kind)


func test_dust_desert_is_sparse() -> void:
	var planet := _planet("water", ["carbon", "copper"])
	for id: int in SAMPLE:
		assert_true(HexProps.props(7, id, "dust_desert", planet).size() <= 1, "region %d" % id)


func test_a_prop_takes_its_planets_colours() -> void:
	var rock := {"kind": "rock", "at": Vector2.ZERO, "size": 0.2}
	var iron := PlanetPalettes.for_planet(_planet("water", ["iron", "carbon"]))
	var crystal := PlanetPalettes.for_planet(_planet("water", ["crystal", "silicon"]))
	assert_true(
		HexProps.color_of(rock, "highlands", iron) != HexProps.color_of(rock, "highlands", crystal)
	)
	var spike := {"kind": "spike", "at": Vector2.ZERO, "size": 0.2, "material": "iron"}
	var shard := {"kind": "shard", "at": Vector2.ZERO, "size": 0.2, "material": "crystal"}
	assert_true(
		HexProps.color_of(spike, "plains", iron) != HexProps.color_of(shard, "plains", iron)
	)


func test_the_same_seed_gives_the_same_props() -> void:
	var planet := _planet("water", ["carbon", "iron", "copper"])
	var differ := 0
	for id: int in SAMPLE:
		var props := HexProps.props(42, id, "plains", planet)
		assert_eq(HexProps.props(42, id, "plains", planet), props, "region %d" % id)
		if HexProps.props(43, id, "plains", planet) != props:
			differ += 1
	assert_true(differ * 2 > SAMPLE, "%d of %d differ" % [differ, SAMPLE])


func test_the_same_seed_gives_the_same_grown_hexes() -> void:
	var grown := 0
	var differ := 0
	for id: int in SAMPLE:
		assert_eq(HexProps.grown(42, id), HexProps.grown(42, id), "region %d" % id)
		if HexProps.grown(42, id):
			grown += 1
		if HexProps.grown(43, id) != HexProps.grown(42, id):
			differ += 1
	assert_true(grown > 0 and grown < SAMPLE, "%d of %d grown" % [grown, SAMPLE])
	assert_true(differ > 0, "another seed grows other hexes")


func test_seed_42_has_a_stand_of_three_grown_plains() -> void:
	# On the game's map: the stands are the ones a player sees at seed 42.
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var map := RegionMap.generate(42, PlanetGenerator.generate(42, false))
	var grown := {}
	for region: Dictionary in map.regions:
		if region["biome"] == "plains" and HexProps.grown(42, region["id"]):
			grown[region["id"]] = true
	var largest := _largest_stand(grown)
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	assert_true(largest >= 3, "largest stand %d" % largest)


## The most grown hexes that touch one another, in hexes.
func _largest_stand(grown: Dictionary) -> int:
	var largest := 0
	var seen := {}
	for start: int in grown:
		if seen.has(start):
			continue
		var stand: Array[int] = [start]
		seen[start] = true
		var index := 0
		while index < stand.size():
			for side: int in 6:
				var across := MapPlane.neighbour_across(stand[index], side)
				if grown.has(across) and not seen.has(across):
					seen[across] = true
					stand.append(across)
			index += 1
		largest = maxi(largest, stand.size())
	return largest


func test_a_grown_hex_is_dense_inside_its_edge() -> void:
	var planet := _planet("water", ["carbon", "copper", "silicon"])
	var checked := 0
	for id: int in SAMPLE:
		if not HexProps.grown(42, id):
			continue
		checked += 1
		var props := HexProps.props(42, id, "plains", planet)
		assert_true(props.size() >= 12 and props.size() <= 18, "region %d: %d" % [id, props.size()])
		for index: int in props.size():
			var prop: Dictionary = props[index]
			for point: Vector2 in HexProps.SHAPES[prop["kind"]]:
				var spot: Vector2 = prop["at"] + point * prop["size"]
				assert_true(_in_hex(spot), "region %d: %s" % [id, spot])
			for other: int in range(index + 1, props.size()):
				var gap: float = (prop["at"] as Vector2).distance_to(props[other]["at"])
				assert_true(gap >= 0.18, "region %d" % id)
			if index > 0:
				assert_true(props[index - 1]["at"].y <= prop["at"].y, "back to front")
	assert_true(checked > 0, "some grown hexes")


func test_grown_hexes_are_only_plains() -> void:
	var planet := _planet("water", ["carbon", "iron"])
	for id: int in SAMPLE:
		if HexProps.grown(7, id):
			assert_true(HexProps.props(7, id, "dust_desert", planet).size() <= 1)
			assert_true(HexProps.props(7, id, "highlands", planet).size() <= HexProps.MAX_PROPS)


func test_unknown_biomes_have_no_props() -> void:
	var planet := _planet("water", ["carbon", "iron"])
	for id: int in SAMPLE:
		assert_eq(HexProps.props(7, id, "made_up", planet).size(), 0)


func test_every_prop_kind_has_lit_and_shaded_faces() -> void:
	for kind: String in HexProps.SHAPES:
		var outline := PackedVector2Array(HexProps.SHAPES[kind])
		var middle := HexProps._centroid(outline)
		assert_true(HexProps._cut(outline, middle, Vector2.ONE / sqrt(2.0)).size() >= 3, kind)
		assert_true(HexProps._cut(outline, middle, -Vector2.ONE / sqrt(2.0)).size() >= 3, kind)


func test_a_hex_whose_biome_changed_shows_its_new_props() -> void:
	var planet := _planet("methane", ["iron", "sulfur"])
	var map := RegionMap.new()
	for id: int in 40:
		map.regions.append({"id": id, "biome": "highlands"})
	var board: Control = HexBoard.new()
	board.setup(map, 42, planet)
	var id := 0
	while board.hex_props(id).is_empty():
		id += 1
	assert_eq(board.hex_props(id)[0]["kind"], "rock")
	board._biomes[id] = "open_sea"
	assert_eq(board.hex_props(id), HexProps.props(42, id, "open_sea", planet))
	board.free()


## Whether a point lies inside a pointy-top hex of radius 1 around the origin.
func _in_hex(spot: Vector2) -> bool:
	var across := absf(spot.x)
	return across <= sqrt(3.0) / 2.0 + 0.0001 and across / sqrt(3.0) + absf(spot.y) <= 1.0001


func test_a_grown_hex_turned_desert_loses_its_stand() -> void:
	var planet := _planet("water", ["carbon", "iron"])
	var map := RegionMap.new()
	for id: int in 40:
		map.regions.append({"id": id, "biome": "plains"})
	var board: Control = HexBoard.new()
	board.setup(map, 42, planet)
	var id := 0
	while not HexProps.grown(42, id):
		id += 1
	assert_true(board.hex_props(id).size() >= HexProps.GROWN_MIN)
	board._biomes[id] = "dust_desert"
	assert_true(board.hex_props(id).size() <= 1)
	board.free()


func _kinds(planet: RefCounted, biome: String) -> Array[String]:
	var kinds: Array[String] = []
	for id: int in SAMPLE:
		for prop: Dictionary in HexProps.props(7, id, biome, planet):
			kinds.append(prop["kind"])
	return kinds


func _planet(liquid: String, geology: Array[String]) -> RefCounted:
	var planet := Planet.new()
	planet.liquid = liquid
	planet.geology = geology
	planet.light = 2
	planet.atmosphere = 2
	return planet
