extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const Sparks := preload("res://src/game/sparks.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const Phone := preload("res://tests/ui/phone.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const PointFly := preload("res://src/ui/point_fly.gd")

const REGION := 7


func test_a_tap_on_a_spark_collects_it_and_does_not_open_the_region() -> void:
	var game := _game_with_spark()
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	assert_eq(board.sparks, [REGION] as Array[int])
	var before: int = game.evolution_points
	board.region_tapped.emit(REGION)
	assert_true(game.evolution_points > before, "the spark pays")
	assert_eq(board.selected, -1, "the tap only collects")
	assert_eq(board.sparks, [] as Array[int])
	assert_eq(screen.get_node("%TopBar/%Points").text, "%d EP" % before, "waits for the label")
	board.region_tapped.emit(REGION)
	assert_eq(board.selected, REGION, "the next tap opens the region")
	assert_eq(game.evolution_points - before, game.last_step_points[0]["amount"], "paid once")
	screen.free()


## A spark's points fly to the bar like every other source, in the spark's colour.
func test_a_collected_spark_flies_its_points_to_the_bar() -> void:
	var game := _game_with_spark()
	var screen := _open_screen(game)
	var before: int = game.evolution_points
	screen.get_node("%Board").region_tapped.emit(REGION)
	var fly: Control = screen.get("_point_fly")
	var labels: Array[Label] = fly.labels()
	assert_eq(labels.size(), 1, "one label flies")
	assert_eq(labels[0].text, "+%d" % (game.evolution_points - before))
	assert_eq(
		labels[0].get_theme_color("font_color"), PointFly.SOURCE_COLORS[PointFly.POINTS_SPARK]
	)
	screen.free()


## On a board of 4 × 4 hexes, as large as on the 6 × 5 map before 64 × 40: the tests'
## 8 × 6 board has hexes too small on a phone for a spark of 20 px.
func test_the_spark_on_a_phone_sits_in_its_hex_clear_of_the_number_and_badges() -> void:
	RegionMap.use_size(4, 4)
	var game := _game_with_spark()
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	var spark: Rect2 = board.spark_rect(REGION)
	assert_true(board.hex_rect(REGION).encloses(spark), "inside the hex")
	assert_true(spark.size.x >= 20.0, "big enough to see and tap: %s" % spark)
	var number_half := Vector2(HexBoard.NUMBER_SIZE, HexBoard.NUMBER_SIZE / 2.0)
	for center: Vector2 in [board.population_center(REGION), board.rival_center(REGION)]:
		var number := Rect2(center - number_half, number_half * 2.0)
		assert_true(not spark.intersects(number), "clear of the number at %s" % center)
	assert_true(not spark.intersects(board.predator_rect(REGION)), "clear of the predators")
	assert_true(not spark.intersects(board.fight_rect(REGION)), "clear of the fight icon")
	phone.free()
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)


func _game_with_spark() -> RefCounted:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	game.populations = {REGION: 2400}
	game.sparks = {REGION: Sparks.LIFE_STEPS}
	return game


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
