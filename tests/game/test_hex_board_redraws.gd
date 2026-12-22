extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const FRAMES := 4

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
	for layer: String in ["board", "detail", "marks", "lifted_marks"]:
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
	var counts := {id: 3}
	var game: RefCounted = GameState.new_game(42, false)
	var game_rivals: Array[Dictionary] = game.rivals
	# No pulse: it would redraw the sparks on every frame.
	board.set_process(false)
	var setters: Dictionary = {
		"show_sparks": func() -> void: board.show_sparks(ids),
		"show_shrinking": func() -> void: board.show_shrinking(ids),
		"show_closed": func() -> void: board.show_closed(ids),
		"show_events": func() -> void: board.show_events(ids, more),
		"show_predators": func() -> void: board.show_predators(counts),
		"show_rivals": func() -> void: board.show_rivals(game_rivals),
	}
	for setter: String in setters:
		var show: Callable = setters[setter]
		ids.assign([id])
		counts[id] = 3
		game_rivals[0]["populations"][id] = 7
		show.call()
		await _frame()
		var draws := _count_draws(board)
		show.call()
		await _frame()
		assert_eq(draws.values().max(), 0, "%s again draws nothing: %s" % [setter, draws])
		ids.append(id + 2)
		counts[id] = 4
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
## props of the detail.
func test_a_fight_glow_draws_only_the_marks() -> void:
	var board: HexBoard = await _board()
	var draws := _count_draws(board)
	board.fight_glow = 0.5
	board.blend = 0.5
	await _frame()
	assert_true(draws["marks"] > 0, "the marks: %s" % draws)
	assert_eq(draws["detail"], 0, "not the detail")
	assert_eq(draws["board"], 0, "not the far dots, which the detail covers")
	board.free()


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
	await _frame()
	return board


func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame


## Layer name → how often it drew since.
func _count_draws(board: HexBoard) -> Dictionary:
	var layers: Dictionary = {
		"board": board,
		"detail": board._detail,
		"marks": board._marks,
		"lifted_marks": board._lifted_marks,
		"sparks": board._sparks,
		"lifted_sparks": board._lifted_sparks,
	}
	var draws := {}
	for layer: String in layers:
		draws[layer] = 0
		var count := func() -> void: draws[layer] += 1
		(layers[layer] as CanvasItem).draw.connect(count)
		_counters.append([layers[layer], count])
	return draws


func _stop_counting() -> void:
	for counter: Array in _counters:
		(counter[0] as CanvasItem).draw.disconnect(counter[1])
	_counters = []
