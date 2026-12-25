extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")


func test_banner_shows_three_turns_before_an_event_and_none_after_it_ends() -> void:
	var game := _game_with_quake_on_region_0(5, 6)
	var screen := _open_screen(game)
	assert_eq(_banner_texts(screen), [] as Array[String], "turn 1 is too early")
	var board: Control = screen.get_node("%Board")
	_end_turns(screen, 1)
	assert_eq(_banner_texts(screen), ["Quake in about %s" % _years(3)] as Array[String])
	assert_eq(board.warned, [0] as Array[int])
	_end_turns(screen, 2)
	assert_eq(_banner_texts(screen), ["Quake in about %s" % _years(1)] as Array[String])
	_end_turns(screen, 1)
	assert_eq(_banner_texts(screen), ["Quake: %s left" % _years(2)] as Array[String])
	assert_eq(board.struck, [0] as Array[int])
	assert_eq(board.warned, [] as Array[int])
	_end_turns(screen, 1)
	assert_eq(_banner_texts(screen), ["Quake: %s left" % _years(1)] as Array[String])
	_end_turns(screen, 1)
	assert_eq(_banner_texts(screen), [] as Array[String], "the quake has ended")
	assert_eq(board.struck, [] as Array[int])
	screen.free()


## A line around the whole planet tells the player nothing, so a coming global event has
## only its banner. A regional one coming at the same time still warns its regions.
func test_a_coming_global_event_shows_its_banner_and_warns_no_hex() -> void:
	var game := _game_with_quake_on_region_0(5, 6)
	var everywhere: Array[int] = []
	for region: Dictionary in game.region_map.regions:
		everywhere.append(region["id"])
	game.events.append(
		{"event_id": "solar_flare", "start_turn": 5, "end_turn": 6, "regions": everywhere}
	)
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	_end_turns(screen, 1)
	var banners := _banner_texts(screen)
	assert_true(banners.has("Solar Flare in about %s" % _years(3)), str(banners))
	assert_eq(board.warned, [0] as Array[int], "only the quake's region")
	_end_turns(screen, 3)
	var missing := everywhere.filter(func(id: int) -> bool: return not board.struck.has(id))
	assert_eq(missing, [], "the strike still tints the planet")
	screen.free()


func test_the_info_area_has_no_idle_hint_before_a_tap() -> void:
	var screen := _open_screen(_game_with_quake_on_region_0(5, 6))
	var info: String = screen.get_node("%Info").text
	assert_true(not info.contains("Tap a hex with a population"), info)
	screen.free()


## The notifications sit between the top bar and the board, in this order (decided
## 11 Dec 2026).
func test_the_notifications_sit_between_the_top_bar_and_the_board() -> void:
	var screen := _open_screen(_game_with_quake_on_region_0(2, 3))
	var stack: Node = screen.get_node("%TopLeft")
	var values_index: int = screen.get_node("%ValuesPanel").get_index()
	var order: Array[String] = ["%FightNews", "%EventNews", "%EventBanners"]
	for step: int in order.size():
		var node: Node = screen.get_node(order[step])
		assert_eq(node.get_parent(), stack, order[step])
		assert_eq(node.get_index(), values_index + 1 + step, order[step])
	assert_eq(screen.get_node("%Board").get_index(), 0, "the board lies under everything")
	screen.free()


func test_tapping_a_banner_shows_what_the_event_changes_and_why() -> void:
	var game := _game_with_quake_on_region_0(3, 4)
	game.events[0]["event_id"] = "radiation_storm"
	game.planet.radiation = 3
	var screen := _open_screen(game)
	(screen.get_node("%EventBanners").get_child(0) as Button).pressed.emit()
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("Radiation Storm"), info)
	assert_true(info.contains("A crackling storm"), info)
	assert_true(info.contains("%s +2 for %s" % [ConditionIcons.icon("radiation"), _years(3)]), info)
	assert_true(info.contains("because radiation is 3"), info)
	screen.free()


func test_a_banner_shows_the_event_changes_as_icons_and_still_takes_taps() -> void:
	var game := _game_with_quake_on_region_0(3, 4)
	var screen := _open_screen(game)
	var banner: Button = screen.get_node("%EventBanners").get_child(0)
	var changes: RichTextLabel = banner.find_child("Changes", true, false)
	assert_eq(changes.text, "%s +1" % ConditionIcons.icon("gravity"))
	screen.free()


## The label over the banner takes the mouse so its icons name themselves on a computer,
## and a tap on it still reaches the banner.
func test_a_tap_on_the_banner_icons_shows_the_event_and_the_icons_name_themselves() -> void:
	var game := _game_with_quake_on_region_0(3, 4)
	var screen := _open_screen(game)
	await DragInput.lay_out()
	var changes: RichTextLabel = screen.get_node("%EventBanners").get_child(0).find_child(
		"Changes", true, false
	)
	assert_eq(changes.mouse_filter, Control.MOUSE_FILTER_PASS)
	var on_icon := Vector2(changes.size.x - ConditionIcons.ICON_SIZE * 2, changes.size.y / 2)
	assert_eq(changes.get_tooltip(on_icon), "Gravity")
	assert_true(not screen.get_node("%Info").text.contains("Quake"), "no event before the tap")
	DragInput.tap(changes.get_global_transform() * on_icon)
	assert_true(screen.get_node("%Info").text.contains("Quake"), screen.get_node("%Info").text)
	screen.free()


## Since #238 an event changes the dials, not the fit, so the fit shows no event.
func test_tapping_a_struck_hex_shows_the_changed_dial_and_the_fit() -> void:
	var game := _game_with_quake_on_region_0(1, 2)
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(0)
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("fit 100%\n"), info)
	assert_true(info.contains("%s 3 (+1)" % ConditionIcons.icon("gravity")), info)
	screen.free()


func test_tapping_a_warned_hex_shows_what_the_event_will_change() -> void:
	var game := _game_with_quake_on_region_0(3, 4)
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(0)
	var info: String = screen.get_node("%Info").text
	var warning := "Quake in about %s: %s +1" % [_years(2), ConditionIcons.icon("gravity")]
	assert_true(info.contains(warning), info)
	var endure := StatScore.heaviest_text(
		TraitStats.of(game.species_traits()), StatScore.EVENT, game.weights_of(0)
	)
	assert_true(info.contains("Endure by: %s" % endure), info)
	screen.free()


func test_end_turn_tells_of_an_event_start_end_and_survival_points() -> void:
	var game := OpenMap.home_everywhere(_game_with_quake_on_region_0(2, 2))
	var screen := _open_screen(game)
	var news: Label = screen.get_node("%EventNews")
	assert_true(not news.visible, "no news before a turn")
	_end_turns(screen, 1)
	assert_eq(news.text, "Quake starts")
	_end_turns(screen, 1)
	assert_eq(news.text, "Quake ends\nSurvivors: +%d EP" % GameState.EVENT_SURVIVAL_POINTS)
	_end_turns(screen, 1)
	assert_true(not news.visible, "nothing happened")
	# Without points no step of a tree can be taken, so no hint asks to evolve.
	game.evolution_points = 0
	screen._show_hints()
	var hints: Control = screen.get_node("HintPanel")
	screen.get_node("%HintButton").pressed.emit()
	# A species that fits needs no hint; the page only tells why its life rises.
	assert_true(
		hints.lines().all(func(line: String) -> bool: return line.ends_with(" is growing well.")),
		str(hints.lines())
	)
	assert_true(not screen.get_node("%HintDot").visible, "no dot without hints")
	screen.free()


func test_two_banners_and_the_news_fit_a_720_by_1280_screen() -> void:
	var game := OpenMap.home_everywhere(_game_with_quake_on_region_0(2, 3))
	# A low fit makes region 0 shrink, so the turn has a hint.
	game.tree[0].merge(FitTraits.at(25), true)
	game.tree = game.tree.duplicate()
	game.three._changed()
	game.events.append({"event_id": "drought", "start_turn": 1, "end_turn": 1, "regions": [1]})
	game.events.append({"event_id": "drought", "start_turn": 5, "end_turn": 6, "regions": [1]})
	game.event_types["drought"] = {
		"name": "Drought", "scope": "regional", "modifiers": {"light": -1}
	}
	var tree := Engine.get_main_loop() as SceneTree
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	tree.root.add_child(viewport)
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	viewport.add_child(screen)
	_end_turns(screen, 1)
	await tree.process_frame
	await tree.process_frame
	assert_eq(screen.get_node("%EventBanners").get_child_count(), 2, "two banners")
	assert_eq((screen.get_node("%EventNews") as Label).text, "Quake starts\nDrought ends")
	screen.get_node("%HintButton").pressed.emit()
	var hints: Array[String] = screen.get_node("HintPanel").lines()
	assert_true(
		hints.any(func(line: String) -> bool: return line.contains(" shrinks: ")), str(hints)
	)
	var visible_area := Rect2(0, 0, 720, 1280)
	for node_path: String in ["%TopBar/%Turn", "%SpeedBar"]:
		var rect: Rect2 = (screen.get_node(node_path) as Control).get_global_rect()
		assert_true(visible_area.encloses(rect), "%s at %s" % [node_path, rect])
	viewport.free()


## Five seeds, wild and mild: each takes seconds, and more seeds make the suite slow. A
## species that dies out ends its game early: the map shows the end panel and plays no
## more turns.
func test_screen_plays_twenty_turns_on_five_seeds() -> void:
	for seed_value: int in 5:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		for _turn: int in 20:
			_end_turns(screen, 1)
			if game.populations.is_empty():
				break
			for region_id: int in game.region_map.regions.size():
				screen.get_node("%Board").region_tapped.emit(region_id)
			for banner: Node in screen.get_node("%EventBanners").get_children():
				(banner as Button).pressed.emit()
		if game.populations.is_empty():
			assert_true(screen.get_node("%EndPanel").visible, "seed %d: the end" % seed_value)
			assert_true(not screen.clock_runs(), "seed %d: time stops" % seed_value)
		else:
			assert_eq(game.turn, 21)
		screen.free()


## A game whose species fits every level land fully, with gravity 2 in region 0 and a
## single quake (gravity +1) on region 0 from start_turn to end_turn.
func _game_with_quake_on_region_0(start_turn: int, end_turn: int) -> RefCounted:
	# Without drift, which would take the one trait away on the tests' small map.
	var game := FitTraits.without_drift(FitTraits.level_lands(GameState.new_game(3, true)))
	var full := FitTraits.full()
	full.merge({"id": "full", "name": "Full", "tier": 1})
	game.tree = [full]
	game.unlocked = ["full"] as Array[String]
	OpenMap.all_open(game)
	game.starting_count = 1
	game.populations = {0: 1000}
	game.region_map.regions[0]["dials"]["gravity"] = 2
	game.events = [
		{"event_id": "quake", "start_turn": start_turn, "end_turn": end_turn, "regions": [0]}
	]
	return game


func _end_turns(screen: Control, count: int) -> void:
	for _turn: int in count:
		MapClock.run_skip(screen)


func _years(skips: int) -> String:
	return GameState.years_text(skips)


func _banner_texts(screen: Control) -> Array[String]:
	var texts: Array[String] = []
	for banner: Node in screen.get_node("%EventBanners").get_children():
		texts.append((banner.find_child("Text", true, false) as Label).text)
	return texts


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
