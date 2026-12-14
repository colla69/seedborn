## The points of a step fly from their regions to the top bar, coloured by source, and the
## bar counts them as they arrive.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const PointFly := preload("res://src/ui/point_fly.gd")
const MapClock := preload("res://tests/game/map_clock.gd")

## A hair more than a label's whole flight.
const ARRIVAL_SECONDS := PointFly.FLY_SECONDS + 0.2


func test_a_region_takes_the_sum_and_the_colour_of_its_largest_source() -> void:
	var payments: Array[Dictionary] = [
		{"region": 3, "amount": 1, "source": GameState.POINTS_BASE},
		{"region": 3, "amount": 4, "source": GameState.POINTS_EVENT},
		{"region": GameState.NO_REGION, "amount": 2, "source": GameState.POINTS_TRAIT},
		{"region": 7, "amount": 2, "source": GameState.POINTS_PRESSURE},
	]
	var expected: Array[Dictionary] = [
		{"region": 3, "amount": 5, "color": PointFly.color_of(GameState.POINTS_EVENT)},
		{
			"region": GameState.NO_REGION,
			"amount": 2,
			"color": PointFly.color_of(GameState.POINTS_TRAIT),
		},
		{"region": 7, "amount": 2, "color": PointFly.color_of(GameState.POINTS_PRESSURE)},
	]
	assert_eq(PointFly.groups(payments), expected)


func test_each_source_has_its_own_colour() -> void:
	var sources := [
		GameState.POINTS_BASE,
		GameState.POINTS_PRESSURE,
		GameState.POINTS_EVENT,
		GameState.POINTS_TRAIT,
		GameState.POINTS_RECORD,
		PointFly.POINTS_SPARK,
	]
	var colors := {}
	for source: String in sources:
		assert_true(PointFly.SOURCE_COLORS.has(source), source)
		colors[PointFly.color_of(source)] = source
	assert_eq(colors.size(), sources.size(), "no two sources share a colour")


## Two regions earn points: two labels start on their hexes, and the bar counts up to the
## game's points as they arrive. A region without points gets no label.
func test_points_fly_from_their_regions_and_the_bar_counts_them_in() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	var points: Label = screen.get_node("%TopBar/%Points")
	# Regions at the start, which the board shows when it opens.
	var first: int = game.start_region
	var second: int = game.region_map.regions[first]["neighbors"][0]
	game.last_step_points = (
		[
			{"region": first, "amount": 3, "source": GameState.POINTS_PRESSURE},
			{"region": first, "amount": 1, "source": GameState.POINTS_BASE},
			{"region": second, "amount": 1, "source": GameState.POINTS_BASE},
		]
		as Array[Dictionary]
	)
	game.evolution_points += 5
	var fly: Control = screen.get("_point_fly")
	fly.fly_step()
	var labels: Array[Label] = fly.labels()
	assert_eq(labels.size(), 2, "one label for each region with points")
	var expected := {
		first: ["+4", PointFly.color_of(GameState.POINTS_PRESSURE)],
		second: ["+1", PointFly.color_of(GameState.POINTS_BASE)],
	}
	for index: int in labels.size():
		var region_id: int = expected.keys()[index]
		var label := labels[index]
		var hex: Vector2 = board.get_global_transform() * board.center_of(region_id)
		assert_true(label.get_global_rect().has_point(hex), "label %d on its hex" % region_id)
		assert_eq(label.text, expected[region_id][0], "sum of region %d" % region_id)
		assert_eq(
			label.get_theme_color("font_color"), expected[region_id][1], "colour %d" % region_id
		)
		assert_eq(label.mouse_filter, Control.MOUSE_FILTER_IGNORE, "takes no taps")
	assert_eq(points.text, "%d EP" % (game.evolution_points - 5), "the bar waits for them")
	await screen.get_tree().create_timer(ARRIVAL_SECONDS).timeout
	assert_eq(points.text, "%d EP" % game.evolution_points, "the bar counted them in")
	assert_true(fly.labels().is_empty(), "all arrived")
	phone.free()


func test_the_labels_lie_above_the_board_and_below_the_panels() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	var fly: Control = screen.get("_point_fly")
	assert_true(fly.get_index() > screen.get_node("Margin").get_index(), "above the board")
	for panel: Control in screen.call("_covers"):
		assert_true(fly.get_index() < panel.get_index(), "below %s" % panel.name)
	assert_true(fly.get_index() < screen.get_node("%ActionMenu").get_index(), "below the menu")
	phone.free()


## Under a panel the map is not seen: no label flies, and the bar shows all points.
func test_no_label_flies_while_a_panel_covers_the_map() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%LegendButton").pressed.emit()
	game.last_step_points = (
		[
			{"region": 2, "amount": 3, "source": GameState.POINTS_PRESSURE},
		]
		as Array[Dictionary]
	)
	game.evolution_points += 3
	var fly: Control = screen.get("_point_fly")
	fly.fly_step()
	assert_true(fly.labels().is_empty(), "no label under the guide")
	assert_eq(
		screen.get_node("%TopBar/%Points").text,
		"%d EP" % game.evolution_points,
		"the bar shows all"
	)
	phone.free()


## The tree over the map covers it as a panel does, and once closed it no longer does.
func test_no_label_flies_while_the_tree_lies_over_the_map() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%EvolveButton").pressed.emit()
	game.last_step_points = (
		[
			{"region": 2, "amount": 3, "source": GameState.POINTS_PRESSURE},
		]
		as Array[Dictionary]
	)
	var fly: Control = screen.get("_point_fly")
	fly.fly_step()
	assert_true(fly.labels().is_empty(), "no label under the tree")
	screen.call("_on_tree_closed")
	fly.fly_step()
	assert_eq(fly.labels().size(), 1, "a label once the tree closed")
	phone.free()


## Points earned outside a step, such as a spark's, fly as one label from their region.
func test_points_of_a_region_fly_in_the_colour_of_their_source() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	var points: Label = screen.get_node("%TopBar/%Points")
	var region_id: int = game.start_region
	game.evolution_points += 6
	var fly: Control = screen.get("_point_fly")
	fly.fly_points(region_id, 6, PointFly.POINTS_SPARK)
	var labels: Array[Label] = fly.labels()
	assert_eq(labels.size(), 1, "one label")
	var hex: Vector2 = board.get_global_transform() * board.center_of(region_id)
	assert_true(labels[0].get_global_rect().has_point(hex), "on its hex")
	assert_eq(labels[0].text, "+6")
	assert_eq(labels[0].get_theme_color("font_color"), PointFly.color_of(PointFly.POINTS_SPARK))
	assert_eq(fly.in_flight(), 6)
	assert_eq(points.text, "%d EP" % (game.evolution_points - 6), "the bar waits for it")
	await screen.get_tree().create_timer(ARRIVAL_SECONDS).timeout
	assert_eq(points.text, "%d EP" % game.evolution_points, "the bar counted it in")
	phone.free()


func test_points_of_a_region_do_not_fly_while_a_panel_covers_the_map() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%LegendButton").pressed.emit()
	game.evolution_points += 6
	var fly: Control = screen.get("_point_fly")
	fly.fly_points(game.start_region, 6, PointFly.POINTS_SPARK)
	assert_true(fly.labels().is_empty(), "no label under the guide")
	assert_eq(
		screen.get_node("%TopBar/%Points").text,
		"%d EP" % game.evolution_points,
		"the bar shows all"
	)
	phone.free()


## A real inner step flies its own payments.
func test_an_inner_step_flies_its_points() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%StayButton").pressed.emit()
	var fly: Control = screen.get("_point_fly")
	var paid := false
	# An early step's share can round to no points, so steps run until one pays.
	for step: int in GameState.SKIP_STEPS - 1:
		var flying: int = fly.labels().size()
		screen.pass_time(MapClock.step_seconds(screen) * MapClock.SLACK)
		assert_eq(game.last_steps.size(), step + 1, "one inner step ran")
		var groups := PointFly.groups(game.last_step_points)
		assert_eq(fly.labels().size() - flying, groups.size(), "step %d" % step)
		paid = paid or not groups.is_empty()
	assert_true(paid, "a step paid points")
	phone.free()
