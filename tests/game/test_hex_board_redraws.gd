extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const FRAMES := 4
## The layers of the lifted hex, as _count_draws() names them.
const LIFTED_LAYERS: Array[String] = ["lifted", "lifted_fill", "lifted_marks", "lifted_sparks"]

## The game's map: far out fits the map's height to the board, and on the small test map that
## is still close enough for the detail.
const FULL_MAP := true

## [layer, the counter connected to its draw signal], for _stop_counting().
var _counters: Array[Array] = []


## A pulsing spark redraws only the spark layers. It redrew the whole map on every frame,
## which made a still map with a spark up to six times slower (#505).
func test_a_pulsing_spark_draws_only_the_spark_layers() -> void:
	var board: HexBoard = await _board()
	var spark: Array[int] = [board.region_at(board.size / 2.0)]
	board.show_sparks(spark)
	await _frame()
	var draws := _count_draws(board)
	for frame: int in FRAMES:
		await _frame()
	assert_true(draws["sparks"] > 0, "the spark pulsed: %s" % draws)
	for layer: String in ["fills", "land", "dots", "detail", "tints", "marks", "lifted_marks"]:
		assert_eq(draws[layer], 0, "%s stays as it is" % layer)
	board.free()


func test_far_out_a_spark_draws_nothing() -> void:
	var board: HexBoard = await _board()
	# Narrow, since the test map is small: the whole map's width fills the board far out.
	board.size = Vector2(200, 900)
	board.zoom_to(board.min_radius(), board.size / 2.0)
	var spark: Array[int] = [board.region_at(board.size / 2.0)]
	board.show_sparks(spark)
	await _frame()
	assert_eq(board.detail_alpha(), 0.0, "far out")
	var draws := _count_draws(board)
	for frame: int in FRAMES:
		await _frame()
	assert_eq(draws.values().max(), 0, "nothing drawn: %s" % draws)
	board.free()


func test_under_a_hidden_parent_a_spark_draws_nothing() -> void:
	var board: HexBoard = await _board()
	var parent := Control.new()
	board.get_parent().add_child(parent)
	board.reparent(parent)
	var spark: Array[int] = [board.region_at(board.size / 2.0)]
	board.show_sparks(spark)
	await _frame()
	parent.hide()
	await _frame()
	var draws := _count_draws(board)
	for frame: int in FRAMES:
		await _frame()
	assert_eq(draws.values().max(), 0, "nothing drawn: %s" % draws)
	parent.free()


## Each setter called again with what it shows draws nothing. Called with the same array,
## changed in place, it draws again: the board keeps a copy.
func test_a_setter_draws_only_when_its_value_changed() -> void:
	var board: HexBoard = await _board()
	var id: int = board.region_at(board.size / 2.0)
	var ids: Array[int] = [id]
	var more: Array[int] = [id, id + 1]
	var game: RefCounted = GameState.new_game(42, false)
	var game_rivals: Array[Dictionary] = game.rivals
	# No pulse: it would redraw the sparks on every frame.
	board.set_process(false)
	var setters: Dictionary = {
		"show_sparks": func() -> void: board.show_sparks(ids),
		"show_shrinking": func() -> void: board.show_shrinking(ids),
		"show_closed": func() -> void: board.show_closed(ids),
		"show_events": func() -> void: board.show_events(ids, more),
		"show_rivals": func() -> void: board.show_rivals(game_rivals),
	}
	for setter: String in setters:
		var show: Callable = setters[setter]
		ids.assign([id])
		game_rivals[0]["populations"][id] = 7
		show.call()
		await _frame()
		var draws := _count_draws(board)
		show.call()
		await _frame()
		assert_eq(draws.values().max(), 0, "%s again draws nothing: %s" % [setter, draws])
		ids.append(id + 2)
		game_rivals[0]["populations"][id] = 8
		show.call()
		await _frame()
		assert_true(draws.values().max() > 0, "%s with a changed array draws" % setter)
		_stop_counting()
	board.show_heading(id)
	await _frame()
	var heading_draws := _count_draws(board)
	board.show_heading(id)
	await _frame()
	assert_eq(heading_draws.values().max(), 0, "show_heading again draws nothing")
	board.free()


## The fight outline and the population tween redraw the marks, never the borders and
## props of the detail: the clock moves the populations on every frame.
func test_a_fight_glow_draws_only_the_marks() -> void:
	var board: HexBoard = await _board()
	var draws := _count_draws(board)
	board.fight_glow = 0.5
	board.blend = 0.5
	await _frame()
	assert_true(draws["marks"] > 0, "the marks: %s" % draws)
	assert_eq(draws["detail"], 0, "not the detail")
	assert_eq(draws["dots"], 0, "not the far dots, which the detail covers")
	assert_eq(draws["land"], 0, "not the borders and props")
	board.free()


## A pan only moves the drawn land and marks. Every pan step drew every layer again, which
## made a full-screen map slow (#512).
func test_twenty_short_pan_steps_draw_no_layer() -> void:
	var board: HexBoard = await _covered_board()
	var draws := _count_draws(board)
	for step: int in 20:
		board.pan(Vector2(5, 5) if step % 2 == 0 else Vector2(5, -5))
		await _frame()
	assert_eq(draws.values().max(), 0, "nothing drawn: %s" % draws)
	board.free()


## Rolled up into the planet, the board draws the whole map once, so a pan changes only the
## bend's uniforms and the layers' place.
func test_twenty_pan_steps_rolled_up_draw_no_layer() -> void:
	var board: HexBoard = await _board()
	board.zoom_to(board.min_radius(), board.size / 2.0)
	assert_eq(board.bend(), 1.0, "rolled up")
	await _frame()
	var draws := _count_draws(board)
	for step: int in 20:
		board.pan(Vector2(10, 5) if step % 2 == 0 else Vector2(10, -5))
		await _frame()
	assert_eq(draws.values().max(), 0, "nothing drawn: %s" % draws)
	board.free()


## The planet repeats every map width, so turning it sideways never draws: the anchor jumps a
## map width instead. Each sideways roll past a quarter of the map drew the whole planet
## again, 28 to 41 ms in one frame (#603). Each hex the ball shows stays among the drawn ones,
## at the middle of the map and next to a pole, where hexes of the far side show.
func test_turning_the_planet_twice_around_both_ways_draws_no_layer() -> void:
	for place: String in ["middle", "pole"]:
		var board: HexBoard = await _rolled_up_board()
		if place == "pole":
			board.pan(Vector2(0, board.size.y * 10.0))
			board.pan(Vector2(0, -30))
		await _land_drawn(board)
		var draws := _count_draws(board)
		var steps := ceili(2.0 * MapPlane.map_width() * board.zoom_radius / 60.0)
		var jumps := 0
		for shift: Vector2 in [Vector2(-60, 0), Vector2(60, 0)]:
			for step: int in steps:
				var anchor_x: float = board._anchor.x
				board.pan(shift)
				jumps += 1 if board._anchor.x != anchor_x else 0
				_assert_shown_are_drawn(board, "%s step %d" % [place, step])
				await _frame()
		assert_true(jumps >= 4, "the anchor jumped at %s: %d" % [place, jumps])
		# The lifted hex, one hex, draws again at each jump: see the test after this one.
		for layer: String in LIFTED_LAYERS:
			draws.erase(layer)
		assert_eq(draws.values().max(), 0, "nothing drawn at %s: %s" % [place, draws])
		_stop_counting()
		board.free()


## The lifted hex is drawn at its copy nearest the middle, around the anchor, so the jump
## would carry it a map width away, to the hidden side of the ball. It draws again.
func test_the_lifted_hex_draws_again_when_the_anchor_jumps() -> void:
	var board: HexBoard = await _rolled_up_board()
	assert_true(board.lifted_region() >= 0, "a hex is lifted")
	_pan_to_just_before_the_jump(board)
	await _frame()
	var draws := _count_draws(board)
	var anchor_x: float = board._anchor.x
	board.pan(Vector2(-0.02 * board.zoom_radius, 0))
	await _frame()
	assert_true(board._anchor.x != anchor_x, "the anchor jumped")
	for layer: String in LIFTED_LAYERS:
		assert_true(draws[layer] > 0, "%s drew again: %s" % [layer, draws])
	board.free()


## A tap on a hex the ball shows finds the same region just before and just after the
## anchor jumps a map width.
func test_a_tap_finds_the_same_region_across_the_anchor_jump() -> void:
	var board: HexBoard = await _rolled_up_board()
	_pan_to_just_before_the_jump(board)
	var anchor_x: float = board._anchor.x
	var taps: Array[Vector2] = []
	var found: Array[int] = []
	var origin: Vector2 = board._to_board(board._anchor)
	for hex: Dictionary in board._drawn:
		var flat: Vector2 = origin + (hex["at"] as Vector2) * board.zoom_radius
		if board._bend.facing(flat) > 0.3:
			taps.append(board._bend.bent(flat))
			found.append(board.region_at(taps[-1]))
	board.pan(Vector2(-0.02 * board.zoom_radius, 0))
	assert_true(board._anchor.x != anchor_x, "the anchor jumped")
	assert_true(taps.size() > 100, "many taps: %d" % taps.size())
	var moved := 0
	for index: int in taps.size():
		moved += 1 if board.region_at(taps[index]) != found[index] else 0
	assert_eq(moved, 0, "taps that found another region")
	board.free()


## Pans east until the board's middle is 0.01 hex radii short of half a map from the anchor.
func _pan_to_just_before_the_jump(board: HexBoard) -> void:
	var off: float = board.view_center().x - board._anchor.x
	var left := MapPlane.map_width() / 2.0 - 0.01 - off
	board.pan(Vector2(-left * board.zoom_radius, 0))


## Rolled up into the ball, at min_radius(), with every tile of the land drawn that can show.
func _rolled_up_board() -> HexBoard:
	var board: HexBoard = await _board()
	board.zoom_to(board.min_radius(), board.size / 2.0)
	assert_eq(board.bend(), 1.0, "rolled up")
	await _land_drawn(board)
	return board


## Each hex of the board's sheet that MapBend.shows() draws is one of the drawn hexes, at
## the same place.
func _assert_shown_are_drawn(board: HexBoard, when: String) -> void:
	var drawn := {}
	for hex: Dictionary in board.drawn_hexes():
		var centers: Array = drawn.get_or_add(hex["id"], [])
		centers.append(hex["center"])
	var middle: Vector2 = board.view_center()
	var top: float = HexBoard._sheet_top(MapPlane.sheet_of(middle.y))
	var half := MapPlane.map_width() / 2.0 + MapPlane.SQRT3
	var sheet := Rect2(middle.x - half, top + 0.001, half * 2.0, MapPlane.sheet_height() - 0.002)
	var missing := 0
	var shown := 0
	for hex: Dictionary in MapPlane.hexes_in(sheet):
		var flat: Vector2 = board._to_board(hex["center"])
		if not board._bend.shows(flat):
			continue
		shown += 1
		var found := false
		for center: Vector2 in drawn.get(hex["id"], []):
			found = found or center.distance_to(flat) < 0.01
		if not found:
			missing += 1
	assert_true(shown > 0, "the ball shows hexes %s" % when)
	assert_eq(missing, 0, "shown hexes missing %s" % when)


## The weather's mesh is built once for a cover. Frames, its clock and a pan or zoom inside
## the cover only change its uniforms and its place.
func test_the_weather_mesh_is_built_once_for_a_cover() -> void:
	var board: HexBoard = await _covered_board()
	var region: int = board.region_at(board.size / 2.0)
	var events: Array[Dictionary] = [
		{
			"key": "dust_storm@3",
			"event_id": "dust_storm",
			"regions": [region],
			"global": false,
			"striking": true,
		},
	]
	board.show_weather(events)
	var builds: int = board._weather.mesh_builds
	assert_true(builds > 0, "the mesh is built")
	for step: int in 10:
		board._process(0.1)
		await _frame()
	assert_eq(board._weather.mesh_builds, builds, "frames and the clock")
	for step: int in 10:
		board.pan(Vector2(5, 5) if step % 2 == 0 else Vector2(5, -5))
		board.zoom_by(1.01, board.size / 2.0)
		await _frame()
	assert_eq(board._weather.mesh_builds, builds, "a pan and a zoom inside the cover")
	board.free()


## The marks keep their sizes in px, so a zoom step draws them again; the land only scales.
func test_twenty_zoom_steps_inside_the_drawn_area_draw_only_what_is_in_px() -> void:
	var board: HexBoard = await _covered_board()
	var draws := _count_draws(board)
	for step: int in 20:
		board.zoom_by(1.01, board.size / 2.0)
		await _frame()
	assert_true(draws["marks"] > 0, "the marks: %s" % draws)
	for layer: String in ["fills", "land", "dots"]:
		assert_eq(draws[layer], 0, "%s only scales: %s" % [layer, draws])
	board.free()


## The warning line is in hex radii, so a zoom only scales it. Drawn again in px on every
## zoom step, with each warned hex in its own call, it made a global event slow (#590).
func test_a_zoom_step_does_not_draw_the_warning_line_again() -> void:
	var board: HexBoard = await _covered_board()
	var ids: Array[int] = []
	for hex: Dictionary in board.visible_hexes():
		ids.append(hex["id"])
	board.show_events(ids, [] as Array[int])
	await _frame()
	assert_true(board.detail_alpha() > 0.0, "the detail shows")
	var draws := _count_draws(board)
	board.zoom_by(1.01, board.size / 2.0)
	await _frame()
	assert_eq(draws["warnings"], 0, "the warning line only scales: %s" % draws)
	assert_true(draws["marks"] > 0, "a zoom step that kept the cover: %s" % draws)
	board.free()


func test_the_warning_line_fades_with_the_detail_and_bends_with_the_map() -> void:
	var board: HexBoard = await _board()
	assert_true(board._warnings.is_visible_in_tree(), "close up")
	assert_true(board._warnings.use_parent_material, "the detail's material")
	assert_eq(board._warnings.get_parent(), board._detail, "inside the detail")
	board.zoom_to(board.min_radius(), board.size / 2.0)
	assert_eq(board.bend(), 1.0, "rolled up")
	assert_eq(board._detail.material, board._bend_material, "the bend")
	board.size = Vector2(200, 900)
	board.zoom_to(board.min_radius(), board.size / 2.0)
	assert_eq(board.detail_alpha(), 0.0, "far out")
	assert_true(not board._warnings.is_visible_in_tree(), "hidden far out")
	board.free()


## The layers with marks go only to the regions that have one. Going through all of the
## planet's hexes for each of them made every redraw slow, most of all rolled up.
func test_the_mark_layers_visit_only_the_marked_regions() -> void:
	var board: HexBoard = await _board()
	board.zoom_to(board.min_radius(), board.size / 2.0)
	var marked := {5: true, 9: true}
	var visited := board._drawn_in([marked, {9: 40}])
	var ids := {}
	for hex: Dictionary in visited:
		ids[hex["id"]] = true
	assert_eq(ids.keys(), marked.keys(), "only the marked regions")
	var drawn := board._drawn.filter(func(hex: Dictionary) -> bool: return marked.has(hex["id"]))
	assert_eq(visited.size(), drawn.size(), "each of their copies once")
	board.free()


func test_a_pan_past_the_margin_draws_once_and_covers_the_board() -> void:
	var board: HexBoard = await _board()
	board.set_process(false)
	var before := {}
	for node: Node in board._land_borders.get_children():
		before[node] = true
	var draws := _count_draws(board)
	board.pan(Vector2(board.size.x * 0.4, -board.size.y * 0.3))
	await _frame()
	assert_eq(draws["fills"], 1, "fills drawn once: %s" % draws)
	_assert_drawn_cover(board, "after the pan")
	while board.land_waiting() > 0:
		await _frame()
	var new_tiles := 0
	for node: Node in board._land_borders.get_children():
		new_tiles += 0 if before.has(node) else 1
	assert_eq(draws["land"], new_tiles, "each new tile of the land once: %s" % draws)
	assert_eq(board._land_borders.get_child_count(), board._land_tiles.size(), "no old tile")
	board.free()


## The drawn hexes stay under each hex of the board while it crosses the map's seam, where
## _view.x wraps, and a pole, where the map goes on upside down.
func test_a_pan_over_the_seam_and_over_a_pole_leaves_no_gap() -> void:
	var board: HexBoard = await _board()
	board.focus(RegionMap.columns * floori(RegionMap.rows / 2.0))
	var steps := {"seam": Vector2(60, 0), "pole": Vector2(0, 60)}
	for crossing: String in steps:
		var crossed := {"seam": 0, "pole": 0}
		var view_x: float = board._view.x
		var flipped: bool = board.is_flipped()
		for step: int in 40:
			board.pan(steps[crossing])
			crossed["seam"] += 1 if board._view.x > view_x else 0
			crossed["pole"] += 1 if board.is_flipped() != flipped else 0
			view_x = board._view.x
			flipped = board.is_flipped()
			_assert_drawn_cover(board, "%s step %d" % [crossing, step])
		assert_true(crossed[crossing] > 0, "crossed the %s" % crossing)
	board.free()


func test_a_layer_whose_alpha_is_zero_hides() -> void:
	var board: HexBoard = await _board()
	assert_eq(board.detail_alpha(), 1.0, "close up")
	assert_true(not board._dots.visible, "no far dots")
	assert_true(board._detail.visible, "the detail")
	board.size = Vector2(200, 900)
	board.zoom_to(board.min_radius(), board.size / 2.0)
	assert_eq(board.detail_alpha(), 0.0, "far out")
	assert_true(board._dots.visible, "the far dots")
	assert_true(not board._detail.visible, "no detail")
	board.free()


## A board with no pulse, whose hexes cover the margin in full. On the narrow test map,
## _board() zooms out to the far zoom, which leaves the cover drawn close up with almost no
## margin, so a pan past the margin draws it anew first.
func _covered_board() -> HexBoard:
	var board: HexBoard = await _board()
	board.set_process(false)
	board.pan(board.size)
	board.pan(-board.size)
	await _land_drawn(board)
	return board


## Until every tile of the land is drawn. Far out, where the land does not show, it waits.
func _land_drawn(board: HexBoard) -> void:
	await _frame()
	while board.land_waiting() > 0 and board.detail_alpha() > 0.0:
		await _frame()


## Each hex of visible_hexes() is one of the drawn hexes, at the same place.
func _assert_drawn_cover(board: HexBoard, when: String) -> void:
	var drawn := {}
	for hex: Dictionary in board.drawn_hexes():
		var centers: Array = drawn.get_or_add(hex["id"], [])
		centers.append(hex["center"])
	var missing := 0
	for hex: Dictionary in board.visible_hexes():
		var found := false
		for center: Vector2 in drawn.get(hex["id"], []):
			found = found or center.distance_to(hex["center"]) < 0.01
		if not found:
			missing += 1
	assert_eq(missing, 0, "hexes missing %s" % when)


func test_visible_hexes_follow_a_pan_a_zoom_a_resize_and_a_new_map() -> void:
	var board: HexBoard = await _board()
	var changes: Dictionary = {
		"pan": func() -> void: board.pan(Vector2(150, 90)),
		"zoom": func() -> void: board.zoom_by(1.4, board.size / 2.0),
		"resize": func() -> void: board.size = Vector2(500, 700),
	}
	for change: String in changes:
		var before := board.visible_hexes().duplicate()
		(changes[change] as Callable).call()
		var after := board.visible_hexes()
		assert_true(after != before, "%s shows other hexes" % change)
		assert_eq(after, board._hexes_on_board(), "after the %s" % change)
	board.free()
	var fresh: HexBoard = HexBoard.new()
	fresh.size = Vector2(672, 900)
	assert_eq(fresh.visible_hexes().size(), 0, "no map yet")
	var game: RefCounted = GameState.new_game(42, false)
	fresh.setup(game.region_map, 42, game.planet)
	assert_true(fresh.visible_hexes().size() > 0, "the new map's hexes")
	assert_eq(fresh.visible_hexes(), fresh._hexes_on_board())
	fresh.free()


func _board() -> HexBoard:
	var game: RefCounted = GameState.new_game(42, false)
	var board: HexBoard = HexBoard.new()
	board.setup(game.region_map, 42, game.planet)
	board.size = Vector2(672, 900)
	(Engine.get_main_loop() as SceneTree).root.add_child(board)
	board.focus(RegionMap.columns * floori(RegionMap.rows / 2.0) + 2)
	board.zoom_to(HexBoard.DETAIL_RADIUS * 1.3, board.size / 2.0)
	board.show_selection(board.region_at(board.size / 2.0))
	board.show_populations(game.populations, false)
	# Until the selected hex has lifted, whose spring redraws the lifted layers.
	var lifted := (Engine.get_main_loop() as SceneTree).create_timer(HexBoard.LIFT_SECONDS + 0.1)
	await lifted.timeout
	await _land_drawn(board)
	return board


func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame


## Layer name → how often it drew since. The land counts the tiles it drew.
func _count_draws(board: HexBoard) -> Dictionary:
	var draws := {"land": 0}
	var tile_drawn := func(_tile: Node) -> void: draws["land"] += 1
	board._land_borders.child_entered_tree.connect(tile_drawn)
	_counters.append([board._land_borders.child_entered_tree, tile_drawn])
	var layers: Dictionary = {
		"fills": board._fills,
		"dots": board._dots,
		"detail": board._detail,
		"tints": board._tints,
		"warnings": board._warnings,
		"marks": board._marks,
		"lifted": board._lifted,
		"lifted_fill": board._lifted_fill,
		"lifted_marks": board._lifted_marks,
		"sparks": board._sparks,
		"lifted_sparks": board._lifted_sparks,
	}
	for layer: String in layers:
		draws[layer] = 0
		var count := func() -> void: draws[layer] += 1
		(layers[layer] as CanvasItem).draw.connect(count)
		_counters.append([(layers[layer] as CanvasItem).draw, count])
	return draws


func _stop_counting() -> void:
	for counter: Array in _counters:
		(counter[0] as Signal).disconnect(counter[1])
	_counters = []
