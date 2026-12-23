extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const WeatherLayer := preload("res://src/game/weather_layer.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## The uniforms the layer moves or places. None of them may change while time stands still.
const MOVING := ["t", "hint", "roll", "gone", "origin", "detail", "reach"]


func test_no_events_show_no_weather_and_two_events_two() -> void:
	var board := _board()
	assert_eq(board._weather.get_child_count(), 0, "no weather nodes")
	board.show_weather(_two_events(board))
	assert_eq(board._weather.shown_keys().size(), 2, "two weathers")
	var copies := board._weather.get_children().filter(
		func(node: Node) -> bool: return node is BackBufferCopy
	)
	assert_eq(copies.size(), 2, "a copy of the screen before each")
	board.free()


func test_an_announced_event_grows_its_hint_and_keeps_it_when_it_strikes() -> void:
	var board := _board()
	var id := _middle_region(board)
	var announced := _event("quake", [id], false, false)
	board.show_weather([announced] as Array[Dictionary])
	var key: String = announced["key"]
	_assert_times(board, key, [0.12, 0.0, 0.0], "announced, at the start")
	board._process(2.0)
	_assert_times(board, key, [0.22, 0.0, 0.0], "announced, in the middle")
	board._process(2.0)
	_assert_times(board, key, [0.32, 0.0, 0.0], "announced, at the end")
	board._process(2.0)
	_assert_times(board, key, [0.32, 0.0, 0.0], "announced, after the end")
	var striking := announced.duplicate()
	striking["striking"] = true
	board.show_weather([striking] as Array[Dictionary])
	_assert_times(board, key, [0.32, 0.0, 0.0], "striking, at the start")
	board._process(1.0)
	_assert_times(board, key, [0.32, 0.5, 0.0], "striking, in the middle")
	board._process(1.0)
	_assert_times(board, key, [0.32, 1.0, 0.0], "striking, at the end")
	board._process(1.0)
	_assert_times(board, key, [0.32, 1.0, 0.0], "striking, after the end")
	assert_true(_near(board._weather.uniform_of(key, "t"), 9.0), "t counts every second")
	board.free()


## Also after a load, an event that strikes already rolls in.
func test_an_event_that_strikes_when_it_first_shows_rolls_in() -> void:
	var board := _board()
	var event := _event("volcano", [_middle_region(board)], false, true)
	board.show_weather([event] as Array[Dictionary])
	_assert_times(board, event["key"], [0.12, 0.0, 0.0], "at the start")
	board._process(1.0)
	_assert_times(board, event["key"], [0.12, 0.5, 0.0], "in the middle")
	board.free()


func test_an_ended_event_drifts_off_and_its_nodes_go() -> void:
	var board := _board()
	var events := _two_events(board)
	board.show_weather(events)
	var key: String = events[0]["key"]
	board.show_weather([events[1]] as Array[Dictionary])
	_assert_times(board, key, [0.12, 0.0, 0.0], "ended, at the start")
	board._process(1.5)
	_assert_times(board, key, [0.12, 0.0, 0.5], "ended, in the middle")
	assert_eq(board._weather.get_child_count(), 4, "both still show")
	board._process(1.5)
	assert_eq(board._weather.shown_keys(), [events[1]["key"]] as Array[String], "it has gone")
	assert_eq(board._weather.get_child_count(), 2, "its nodes are freed")
	board.free()


func test_while_time_stands_still_no_weather_moves() -> void:
	var board := _board()
	var events := _two_events(board)
	board.show_weather(events)
	board._process(1.0)
	board.show_weather([events[1]] as Array[Dictionary])
	board.time_flows = false
	var before := _moving_uniforms(board)
	for frame: int in 5:
		board._process(0.5)
	assert_eq(_moving_uniforms(board), before, "nothing moved")
	board.free()


func test_one_hex_weighs_one_in_its_middle_a_third_at_its_corners_and_its_ring_none() -> void:
	var board := _board()
	var id := _middle_region(board)
	var event := _event("drought", [id], false, true)
	board.show_weather([event] as Array[Dictionary])
	var middle := _copy_near_anchor(board, id)
	var mesh: Dictionary = board._weather.mesh_of(event["key"])
	var points: PackedVector2Array = mesh["points"]
	var colors: PackedColorArray = mesh["colors"]
	var checked := {"middle": 0, "corner": 0, "ring": 0}
	for index: int in points.size():
		var distance := points[index].distance_to(middle)
		var weight := colors[index].r
		if distance < 0.01:
			assert_true(_near(weight, 1.0), "the middle: %f" % weight)
			checked["middle"] += 1
		elif absf(distance - 1.0) < 0.01:
			assert_true(_near(weight, 1.0 / 3.0), "a corner: %f" % weight)
			checked["corner"] += 1
		elif distance < 2.1:
			assert_true(_near(weight, 0.0), "the ring at %f: %f" % [distance, weight])
			checked["ring"] += 1
	assert_eq(checked["middle"], 1, "one middle: %s" % checked)
	# Each corner shows once in the hex and once in each of the two ring hexes at it.
	assert_eq(checked["corner"], 18, "the corners: %s" % checked)
	# The six ring hexes' middles, and two corners of each two radii out, each shown by the two
	# ring hexes at it.
	assert_eq(checked["ring"], 6 + 6 * 2, "the ring: %s" % checked)
	board.free()


func test_a_global_event_weighs_one_everywhere_and_has_no_ring() -> void:
	var board := _board()
	var event := _event("ice_age", _all_regions(), true, true)
	board.show_weather([event] as Array[Dictionary])
	var mesh: Dictionary = board._weather.mesh_of(event["key"])
	assert_eq((mesh["points"] as PackedVector2Array).size(), board._drawn.size() * 7)
	for color: Color in mesh["colors"]:
		assert_true(_near(color.r, 1.0), "every weight is 1: %f" % color.r)
	board.free()


## The hexes drawn past the pole, upside down, give each corner they share with a hex on the
## map the same weight.
func test_hexes_that_share_a_corner_give_it_one_weight_also_past_a_pole() -> void:
	var board := _board()
	board.focus(floori(RegionMap.columns / 2.0))
	var pole := Vector2(0.0, MapPlane.POLE_Y) - Vector2(0.0, board._anchor.y)
	var regions := {}
	var past_pole := 0
	for hex: Dictionary in board._drawn:
		var at: Vector2 = hex["at"]
		if at.distance_to(pole) < 2.5:
			regions[hex["id"]] = true
			past_pole += hex["turn"]
	assert_true(past_pole > 0, "some of the area lies past the pole")
	var event := _event("methane_rain", regions.keys(), false, true)
	board.show_weather([event] as Array[Dictionary])
	var mesh: Dictionary = board._weather.mesh_of(event["key"])
	var points: PackedVector2Array = mesh["points"]
	var weights := {}
	var shared := 0
	for index: int in points.size():
		var spot := Vector2i((points[index] * 1000.0).round())
		var weight: float = mesh["colors"][index].r
		if weights.has(spot):
			shared += 1
			assert_true(_near(weights[spot], weight), "one weight at %s" % spot)
		weights[spot] = weight
	assert_true(shared > 0, "the hexes share corners")
	board.free()


func test_a_pan_across_the_wrap_does_not_make_the_origin_jump() -> void:
	var board := _board()
	var row := floori(RegionMap.rows / 2.0) * RegionMap.columns
	board.focus(row)
	var events: Array[Dictionary] = [
		_event("quake", [row], false, true), _event("solar_flare", _all_regions(), true, true)
	]
	board.show_weather(events)
	var origins := _origins(board, events)
	var wrapped := false
	for step: int in 12:
		var view_x: float = board._view.x
		board.pan(Vector2(20, 0))
		wrapped = wrapped or board._view.x > view_x
		var now := _origins(board, events)
		for index: int in events.size():
			var moved: float = (now[index] as Vector2).distance_to(origins[index])
			assert_true(moved < MapPlane.map_width() / 4.0, "%d at step %d" % [index, step])
		origins = now
	assert_true(wrapped, "the view wrapped")
	board.free()


func test_the_center_of_an_area_across_the_wrap_lies_inside_it() -> void:
	var board := _board()
	var row := floori(RegionMap.rows / 2.0) * RegionMap.columns
	var regions := [row, row + RegionMap.columns - 2, row + RegionMap.columns - 1]
	var event := _event("dust_storm", regions, false, false)
	board.show_weather([event] as Array[Dictionary])
	var center: Vector2 = board._weather._shown[event["key"]]["center"]
	assert_true(MapPlane.hex_at(center) in regions, "inside: %s" % center)
	board.free()


## On the test map the board shows the whole map at ZOOM_MAX_RADIUS, flat.
func _board() -> HexBoard:
	var game: RefCounted = GameState.new_game(42, false)
	var board: HexBoard = HexBoard.new()
	board.setup(game.region_map, 42, game.planet)
	board.size = Vector2(672, 900)
	board.focus(RegionMap.columns * floori(RegionMap.rows / 2.0) + 2)
	assert_eq(board.bend(), 0.0, "flat")
	return board


func _event(event_id: String, regions: Array, global: bool, striking: bool) -> Dictionary:
	return {
		"key": "%s@7" % event_id,
		"event_id": event_id,
		"regions": regions,
		"global": global,
		"striking": striking,
	}


func _two_events(board: HexBoard) -> Array[Dictionary]:
	var id := _middle_region(board)
	return [_event("quake", [id], false, true), _event("drought", [id, id + 1], false, false)]


func _middle_region(board: HexBoard) -> int:
	return board.region_at(board.size / 2.0)


func _all_regions() -> Array:
	return range(RegionMap.columns * RegionMap.rows)


## The drawn copy of the region nearest the anchor, around it.
func _copy_near_anchor(board: HexBoard, id: int) -> Vector2:
	var best := Vector2.INF
	for hex: Dictionary in board._copies[id]:
		var at: Vector2 = hex["at"]
		if at.length() < best.length():
			best = at
	return best


func _assert_times(board: HexBoard, key: String, expected: Array, when: String) -> void:
	var names := ["hint", "roll", "gone"]
	for index: int in names.size():
		var value: float = board._weather.uniform_of(key, names[index])
		assert_true(_near(value, expected[index]), "%s %s: %f" % [when, names[index], value])


func _moving_uniforms(board: HexBoard) -> Dictionary:
	var values := {}
	for key: String in board._weather.shown_keys():
		for uniform: String in MOVING:
			values["%s %s" % [key, uniform]] = board._weather.uniform_of(key, uniform)
	return values


func _origins(board: HexBoard, events: Array[Dictionary]) -> Array:
	return events.map(
		func(event: Dictionary) -> Vector2: return board._weather.uniform_of(event["key"], "origin")
	)


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001
