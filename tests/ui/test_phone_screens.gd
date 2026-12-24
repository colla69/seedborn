# gdlint: disable=max-public-methods, max-file-lines
## Every screen, on many seeds, as a phone shows it: nothing reaches past the screen,
## nothing needs a sideways scroll, every button is big enough to tap. A new screen gets
## a test here.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const GameReport := preload("res://src/game/game_report.gd")
const FiveTierTree := preload("res://tests/game/five_tier_tree.gd")
const Bond := preload("res://src/game/bond.gd")
const MainScene := preload("res://src/main.tscn")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const ThreeTreeScreenScene := preload("res://src/game/three_tree_screen.tscn")
const ThreeTreeGames := preload("res://tests/game/three_tree_screen_games.gd")
const IntroPanel := preload("res://src/game/intro_panel.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const TideBox := preload("res://src/ui/tide_box.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")

const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const BookScreenScene := preload("res://src/story/book_screen.tscn")
const GlobePreviewScene := preload("res://src/render/globe_preview.tscn")
const Book := preload("res://src/story/book.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const PlayedGames := preload("res://tests/played_games.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const Happening := preload("res://src/game/happening.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

## Wild and mild seeds enough for every case here. A played game takes seconds, so more
## seeds make the suite slow without finding more.
const SEEDS := 6
const STORY_TURNS := 20
const BOOK_TURNS := 40
## About 48 dp on a typical phone, the least a thumb can tap.
const TAP_HEIGHT := 88.0


## Every visible button and icon of every screen, each with its panels and menus open, at
## 720 x 1280.
func test_every_button_is_tall_enough_to_tap_and_every_icon_names_itself() -> void:
	assert_eq(Phone.MIN_TAP_HEIGHT, TAP_HEIGHT, "the fit tests check the same height")
	var game := _game_with_two_events_on_the_held_region()
	var played := GameState.new_game(5, true)
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(played)
	var on_game := func(screen: Control) -> void: screen.start_with(game)
	var cases: Array[Dictionary] = [
		{
			"name": "debug",
			"scene": MainScene,
			"setup": func(s: Control) -> void: s.start_with(5, true)
		},
		{
			"name": "debug with a report",
			"scene": MainScene,
			"setup": _debug_with_report.bind(5, true),
		},
		{
			"name": "creature steps",
			"scene": MainScene,
			"setup": func(s: Control) -> void: s.start_with(5, true),
			"after": _press.bind("%CreatureStepsButton", FullScreenSheet.FADE_SECONDS)
		},
		{"name": "map after a turn", "scene": MapScreenScene, "setup": on_game, "after": _end_turn},
		{
			"name": "action menu",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _open_menu.bind(game)
		},
		{
			"name": "burger menu",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%BurgerButton", 0.0)
		},
		{
			"name": "voice",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%VoiceButton", 0.0)
		},
		{
			"name": "history",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%HistoryButton", FullScreenSheet.FADE_SECONDS)
		},
		{
			"name": "species",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%TopBar", FullScreenSheet.FADE_SECONDS)
		},
		{
			"name": "species creature",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _tap_creature
		},
		{
			"name": "map guide",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%LegendButton", 0.0)
		},
		{
			"name": "hints",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%HintButton", FullScreenSheet.FADE_SECONDS)
		},
		{
			"name": "intro",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%IntroButton", 0.0)
		},
		{"name": "tree", "scene": TreeScreenScene, "setup": on_game},
		{
			"name": "tree sheet",
			"scene": TreeScreenScene,
			"setup": on_game,
			"after": _open_sheet.bind(game.tree[0]["id"])
		},
		{
			"name": "tree species",
			"scene": TreeScreenScene,
			"setup": on_game,
			"after": _press.bind("%TopBar", FullScreenSheet.FADE_SECONDS)
		},
		{
			"name": "globe of the game",
			"scene": GlobePreviewScene,
			"setup": func(s: Control) -> void: s.show_game(game)
		},
		{
			"name": "book",
			"scene": BookScreenScene,
			"setup": func(s: Control) -> void: s.start_with(played)
		},
	]
	for case: Dictionary in cases:
		var phone := Phone.open(case["scene"], case["setup"])
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		if case.has("after"):
			await (case["after"] as Callable).call(screen)
			await Phone.lay_out()
		var buttons := screen.find_children("*", "BaseButton", true, false)
		assert_true(not buttons.is_empty(), case["name"])
		for node: Node in buttons:
			var button := node as BaseButton
			if button.is_visible_in_tree():
				assert_true(
					button.size.y >= Phone.tap_height(button),
					"%s: %s is %d px high" % [case["name"], button.name, button.size.y]
				)
		_check_icons_name_themselves(screen, case["name"])
		phone.free()


## On a computer, every visible icon names what it means when the mouse rests on it. The
## check rides on the walk above, so the screens open only once.
func _check_icons_name_themselves(screen: Control, case_name: String) -> void:
	for node: Node in screen.find_children("*", "TextureRect", true, false):
		var icon := node as TextureRect
		if icon.is_visible_in_tree() and icon.texture != null:
			assert_true(
				not icon.tooltip_text.is_empty(), "%s: %s has no name" % [case_name, icon.name]
			)
			assert_true(
				icon.mouse_filter != Control.MOUSE_FILTER_IGNORE,
				"%s: %s ignores the mouse" % [case_name, icon.name]
			)


func _end_turn(screen: Control) -> void:
	MapClock.run_skip(screen)


func _open_menu(screen: Control, game: RefCounted) -> void:
	var source: int = game.populations.keys()[0]
	var board: Control = screen.get_node("%Board")
	# A tap on a spark only collects it, and would not select the source.
	game.sparks.clear()
	board.region_tapped.emit(source)
	board.region_tapped.emit(game.region_map.regions[source]["neighbors"][0])
	assert_true(screen.get_node("%ActionMenu").visible, "the action menu opens")


## Presses button, or for the top bar sends stats_pressed, which a tap on its values sends.
func _press(screen: Control, button: String, slide_seconds: float) -> void:
	var node: Node = screen.get_node(button)
	node.emit_signal("stats_pressed" if node.has_signal("stats_pressed") else "pressed")
	await screen.get_tree().create_timer(slide_seconds + 0.1).timeout


## Opens the Species sheet and taps its creature, which then fills the screen.
func _tap_creature(screen: Control) -> void:
	await _press(screen, "%TopBar", FullScreenSheet.FADE_SECONDS)
	var picture: Control = screen.find_child("Creature", true, false)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.global_position = picture.get_global_rect().get_center()
		picture.gui_input.emit(click)
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	var full: Control = screen.find_child("CreatureFullView", true, false)
	assert_eq(full.get_global_rect(), Rect2(Vector2.ZERO, Vector2(Phone.SIZE)), "fills the screen")


func test_the_debug_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var mild := seed_value % 2 == 0
		await _expect_fit(
			MainScene,
			func(screen: Control) -> void: screen.start_with(seed_value, mild),
			"seed %d" % seed_value
		)


## The headless run cannot draw, so the page says so in words, and every row still fits.
func test_the_creature_steps_open_from_debug_fit_a_phone_and_scroll_only_down() -> void:
	var phone := Phone.open(MainScene, func(s: Control) -> void: s.start_with(5, true))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	await _press(screen, "%CreatureStepsButton", FullScreenSheet.FADE_SECONDS)
	var page: Control = screen.find_child("CreatureSteps", false, false)
	assert_true(page != null and page.is_visible_in_tree(), "the page opens from Debug")
	var close: Control = page.find_child("CreatureCloseButton", true, false)
	var close_rect := close.get_global_rect()
	assert_true(
		close_rect.position.x > Phone.SIZE.x / 2.0 and close_rect.position.y < Phone.SIZE.y / 4.0,
		"the X is at the top right: %s" % close_rect
	)
	var scroll: ScrollContainer = page.find_child("StepsScroll", true, false)
	assert_eq(scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED)
	await _expect_fit_scrolled_to_both_ends(phone, scroll)
	assert_true(page.call("cannot_draw"), "the page says the renderer cannot draw")
	(close as BaseButton).pressed.emit()
	await Phone.lay_out()
	assert_true(screen.find_child("CreatureSteps", false, false) == null, "the X closes it")
	phone.free()


func test_the_debug_screen_with_a_report_fits_a_phone() -> void:
	await _expect_fit(MainScene, _debug_with_report.bind(42, false), "with a report")


## The Debug screen as the map opens it, with the report of a new game on the seed.
func _debug_with_report(screen: Control, seed_value: int, mild: bool) -> void:
	screen.start_with(seed_value, mild)
	var place := {
		"year": 0,
		"speed": 1,
		"zoom": 64.0,
		"middle_hex": 0,
		"frames": {},
		"draw_calls": 0,
		"device": {},
		"build": "local",
	}
	screen.keep_report(GameReport.take(GameState.new_game(seed_value, mild), place))


## With a running game, the breakdown and the Add EP button show too.
func test_the_debug_screen_with_a_running_game_fits_a_phone() -> void:
	var game := GameState.new_game(5, true)
	game.end_turn()
	var setup := func(screen: Control) -> void:
		screen.start_with(5, true)
		screen.keep_game(game)
	await _expect_fit(MainScene, setup, "seed 5 with a game")


## Debug with a game on the three trees, and its switch "Three trees", fits too.
func test_the_debug_screen_with_a_three_trees_game_fits_a_phone() -> void:
	var game := GameState.new_game(5, true, true)
	game.evolution_points = 10000
	var setup := func(screen: Control) -> void:
		screen.start_with(5, true)
		screen.keep_game(game)
	await _expect_fit(MainScene, setup, "seed 5 on the three trees")


func test_the_map_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			MapScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value
		)


## Home selected at the start of a game: the way-out hint shows above Info.
func test_the_map_screen_with_the_way_out_hint_fits_a_phone() -> void:
	# The hint shows only while every neighbour of home is closed.
	for seed_value: int in BoxedIn.seeds(SEEDS):
		var game := GameState.new_game(seed_value, true)
		await _expect_fit(
			MapScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value,
			_select_home.bind(game)
		)


## A region in trouble selected: the region info names the trait that keeps more alive.
# Old tree: goes with its code
func test_the_map_screen_with_a_remedy_on_the_region_info_fits_a_phone() -> void:
	var game := DangerGame.make()
	await _expect_fit(
		MapScreenScene,
		func(screen: Control) -> void: screen.start_with(game),
		"in danger",
		_select_in_danger
	)


## The answer page of a region in trouble, with two traits that keep more alive.
func test_the_answer_page_with_two_remedies_fits_a_phone() -> void:
	var game := DangerGame.make()
	DangerGame.add_trait(game, FitTraits.at(80), "second_remedy_with_a_long_name")
	await _expect_fit(
		MapScreenScene,
		func(screen: Control) -> void: screen.start_with(game),
		"answer in danger",
		_open_answer_in_danger
	)


func _select_in_danger(screen: Control) -> void:
	screen.get_node("%Board").region_tapped.emit(0)
	var hint: Button = screen.get_node("%WayOutHint")
	assert_true(hint.text.begins_with("Evolve Shield: "), hint.text)
	await Phone.lay_out()


func _open_answer_in_danger(screen: Control) -> void:
	await _press(screen, "%HintButton", FullScreenSheet.FADE_SECONDS)
	var hints: Control = screen.get("_hints")
	hints.show_answer(0)
	await Phone.lay_out()
	var shown: Array = Happening.answer(screen.get("_game"), 0)["helps"]
	assert_eq(shown[1]["text"], "Evolve Second Remedy With A Long Name.", "%s" % [shown])


func _select_home(screen: Control, game: RefCounted) -> void:
	screen.get_node("%Board").region_tapped.emit(game.start_region)
	assert_true(screen.get_node("%WayOutHint").visible, "the way-out hint shows")
	await Phone.lay_out()


## After a turn the survival line, the news and the dots on Evolve and Hints all show at
## once, each dot inside its button.
func test_the_map_screen_with_its_dots_fits_a_phone() -> void:
	var shown := {}
	# Seed 42 can evolve after its first turn, and has a hint.
	for seed_value: int in range(SEEDS) + [42]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		MapClock.run_skip(screen)
		await Phone.lay_out()
		var label := "seed %d" % seed_value
		assert_true(screen.get_node("%TopBar/%Survival").visible, label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		for dot_name: String in ["EvolveBadge", "HintDot"]:
			var dot: Control = screen.get_node("%" + dot_name)
			var button := dot.get_parent() as Control
			assert_true(button.get_global_rect().encloses(dot.get_global_rect()), label)
			if dot.visible:
				shown[dot_name] = true
		phone.free()
	assert_eq(shown, {"EvolveBadge": true, "HintDot": true}, "a seed showed each dot")


## Each seed's longest turn text of the scripted play, on the map screen. A seed whose
## species meets nothing to tell in STORY_TURNS turns is left out.
func test_the_map_screen_with_its_longest_story_fits_a_phone() -> void:
	var shown := 0
	for seed_value: int in SEEDS:
		var longest_turn := _longest_story_turn(seed_value)
		if longest_turn == 0:
			continue
		shown += 1
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in longest_turn - 1:
			ScriptedPlay.play_turn(game)
		ScriptedPlay.act(game)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		# Ended on the screen, so the news shows beside the story, with no choice's card.
		MapClock.run_skip_and_settle(screen)
		assert_true(screen.get_node("%StoryStrip").visible, "seed %d" % seed_value)
		await Phone.lay_out()
		var label := "seed %d, turn %d" % [seed_value, longest_turn]
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(Phone.overlaps(screen), [] as Array[String], label)
		phone.free()
	assert_true(shown > 0, "no seed told a story")


## The first choice of each seed's scripted play, waiting on the map screen: its passage
## and two answers in a card docked above the bottom bar, both on the phone's screen, the
## story strip covering no hex, and the clock held.
func test_the_map_screen_with_a_choice_fits_a_phone() -> void:
	var shown := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in STORY_TURNS:
			if game.pending_choice != GameState.NO_CHOICE:
				break
			ScriptedPlay.play_turn(game)
		if game.pending_choice == GameState.NO_CHOICE:
			continue
		shown += 1
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		await Phone.lay_out()
		var label := "seed %d, turn %d" % [seed_value, game.turn]
		assert_true(screen.get_node("%ChoiceCard").visible, label)
		assert_true(not screen.clock_runs(), label)
		var phone_rect := Rect2(Vector2.ZERO, Vector2(720, 1280))
		var rect := (screen.get_node("%ChoiceCard") as Control).get_global_rect()
		assert_true(phone_rect.encloses(rect), "%s: the card on screen" % label)
		# The card takes the place of the story, the info, the moods and the bottom row.
		for replaced: String in ["%StoryRow", "%MoodBar", "%BottomBar", "%Board/FindSpeciesButton"]:
			assert_true(not screen.get_node(replaced).visible, "%s: %s hides" % [label, replaced])
		assert_true(not (screen.get_node("%ChoiceTitle") as Label).text.is_empty(), label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(Phone.overlaps(screen), [] as Array[String], label)
		for button: String in ["%FleeButton", "%StayButton"]:
			assert_true((screen.get_node(button) as Control).size.y >= Phone.MIN_TAP_HEIGHT, label)
		phone.free()
	assert_true(shown > 0, "no seed handed a choice")


## The number of scripted turns after which the narrator's text is the longest, or 0
## when it tells nothing.
func _longest_story_turn(seed_value: int) -> int:
	var turns := PlayedGames.plain_turns(seed_value, seed_value % 2 == 0)
	var best_turn := 0
	var best_length := 0
	for turn: int in range(1, STORY_TURNS + 1):
		var length := Narration.text_of(turns[turn]["last_story"]).length()
		if length > best_length:
			best_length = length
			best_turn = turn
	return best_turn


## The notifications sit between the top bar and the board, and a one-line banner is only
## as tall as its text and its margins (decided 11 Dec 2026).
func test_the_map_screen_shows_its_notifications_above_the_board() -> void:
	var game := _game_with_two_events_on_the_held_region()
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	MapClock.run_skip(screen)
	await Phone.lay_out()
	var banners: Control = screen.get_node("%EventBanners")
	assert_true(banners.get_child_count() > 0, "a warning shows")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	var values: Control = screen.get_node("%ValuesPanel")
	var rail_left: float = screen.get_node("%Rail").global_position.x
	for path: String in ["%FightNews", "%EventNews", "%EventBanners"]:
		var notice: Control = screen.get_node(path)
		if not notice.visible:
			continue
		var rect := notice.get_global_rect()
		assert_true(rect.position.y >= values.get_global_rect().end.y, "%s under the values" % path)
		assert_true(rect.end.x <= rail_left, "%s ends left of the rail" % path)
	assert_eq(Phone.overlaps(screen), [] as Array[String], "the notices float apart")
	var clear: Rect2 = screen.get_node("%Board").clear_area
	assert_true(clear.position.y >= banners.get_global_rect().end.y, "the clear area starts below")
	var banner: Control = banners.get_child(0)
	var text: Label = banner.find_child("Text", true, false)
	assert_eq(text.get_line_count(), 1, "a short event fits one line: %s" % text.text)
	var line: float = text.get_line_height()
	assert_true(
		banner.size.y <= line + 16.0 + Phone.SLACK,
		"a one-line banner is %s px for a %s px line" % [banner.size.y, line]
	)
	phone.free()


## The fullest map screen: after a turn, with two banners, Info on any tapped region.
## Info grows upward with its text, so a tap moves neither the board nor the buttons below it.
func test_the_map_screen_after_a_turn_fits_a_phone_on_every_tapped_region() -> void:
	var games: Array[RefCounted] = [_game_with_two_events_on_the_held_region()]
	for seed_value: int in SEEDS:
		games.append(GameState.new_game(seed_value, seed_value % 2 == 0))
	for game: RefCounted in games:
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		# The story strip fades after seconds of real time, not after a tap: hold it.
		screen.get_node("StoryFade").set_process(false)
		MapClock.run_skip(screen)
		if game == games[0]:
			assert_eq(screen.get_node("%EventBanners").get_child_count(), 2, "two banners")
		await Phone.lay_out()
		var bottom_bar: Control = screen.get_node("%EvolveButton").get_parent()
		var board_rect := board.get_global_rect()
		var bar_rect := bottom_bar.get_global_rect()
		for region_id: int in game.region_map.regions.size():
			# A held region is selected on the first tap, which adds the most Info lines.
			board.region_tapped.emit(region_id)
			await Phone.lay_out()
			var label := "seed %d, region %d" % [game.world_seed, region_id]
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
			assert_eq(board.get_global_rect(), board_rect, "%s: the board stays" % label)
			assert_eq(bottom_bar.get_global_rect(), bar_rect, "%s: the bottom bar stays" % label)
			# The second tap clears the selection for the next region.
			board.region_tapped.emit(region_id)
		phone.free()


## For every region, the action menu opened on it lies on the screen, beside the field and
## within one hex's height of it, and off the stat lines at the top. It is opaque, and its
## disabled choices are readable.
func test_the_action_menu_fits_a_phone_on_every_region() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		if seed_value == 0:
			_assert_the_action_menu_is_readable(screen)
		var board: Control = screen.get_node("%Board")
		var menu: Control = screen.get_node("%ActionMenu")
		var top_bar: Control = screen.get_node("%TopBar")
		for target: int in game.region_map.regions.size():
			# A closed hex opens no menu: the species could never head there.
			if not game.is_open(target):
				continue
			var source: int = game.region_map.regions[target]["neighbors"][0]
			game.populations = {source: 10}
			# A finger taps only a field it sees. The view opens on the start region, and
			# a field far from it can lie off the board.
			board.focus(target)
			board.region_tapped.emit(source)
			board.region_tapped.emit(target)
			var label := "seed %d, region %d" % [seed_value, target]
			var field: Rect2 = board.hex_rect(target)
			field.position += board.global_position
			assert_true(menu.visible, label)
			assert_true(
				not menu.get_global_rect().intersects(field),
				"%s: the menu %s covers its field %s" % [label, menu.get_global_rect(), field]
			)
			assert_true(
				_gap_between(menu.get_global_rect(), field) <= field.size.y,
				"%s: the menu %s is far from its field %s" % [label, menu.get_global_rect(), field]
			)
			assert_true(
				not menu.get_global_rect().intersects(top_bar.get_global_rect()),
				"%s: the menu %s covers the stat lines" % [label, menu.get_global_rect()]
			)
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
			# Tapping the selected region again clears the selection for the next one.
			board.region_tapped.emit(source)
		phone.free()


## The menu hides what lies behind it, and a choice that cannot be taken stays as easy to
## read as the Info text on the screen.
func _assert_the_action_menu_is_readable(screen: Control) -> void:
	var menu: Control = screen.get_node("%ActionMenu")
	var choice: Button = screen.get_node("%FightChoice")
	var info: RichTextLabel = screen.get_node("%Info")
	var panel := menu.get_theme_stylebox("panel") as TideBox
	assert_true(panel != null, "the menu has a Tide glass panel")
	assert_eq(panel.fill.a, 1.0, "the menu background is opaque")
	var screen_color: Color = ProjectSettings.get_setting(
		"rendering/environment/defaults/default_clear_color"
	)
	var info_contrast := _contrast(info.get_theme_color("default_color"), screen_color)
	var behind := _behind_disabled(choice, panel.fill)
	var disabled_contrast := _contrast(
		behind.blend(choice.get_theme_color("font_disabled_color")), behind
	)
	assert_true(
		disabled_contrast >= info_contrast * 0.9,
		"disabled text %.1f:1, Info text %.1f:1" % [disabled_contrast, info_contrast]
	)


## How far apart two boxes are, 0 when they touch or overlap.
static func _gap_between(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


## The color behind a disabled button's text: its own box drawn over the panel.
static func _behind_disabled(button: Button, panel_color: Color) -> Color:
	var box := button.get_theme_stylebox("disabled") as TideBox
	if box == null:
		return panel_color
	return panel_color.blend(box.fill)


## The WCAG contrast ratio of two colors, from 1 to 21.
static func _contrast(a: Color, b: Color) -> float:
	var light := maxf(_luminance(a), _luminance(b))
	var dark := minf(_luminance(a), _luminance(b))
	return (light + 0.05) / (dark + 0.05)


static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## Every rival shows on the board, and a tap on its region names it and its traits, while
## the screen still fits.
func test_the_map_screen_shows_rivals_and_their_traits_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		var label := "seed %d" % seed_value
		assert_true(not game.rivals.is_empty(), label)
		for index: int in game.rivals.size():
			var home: int = game.rivals[index]["home"]
			assert_eq(board.rivals.get(home, {}).get("rival", -1), index, label)
			board.region_tapped.emit(home)
			await Phone.lay_out()
			var info: String = screen.get_node("%Info").text
			assert_true(info.contains("Rival: the %s" % game.rivals[index]["name"]), info)
			for entry: Dictionary in game.rival_traits(index):
				assert_true(info.contains(entry["name"]), "%s: %s" % [label, info])
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		phone.free()


## A tap on a hex with predators names them and what protects against them, and the
## screen still fits the phone.
func test_a_tapped_hex_on_the_map_screen_names_its_predators_on_a_phone() -> void:
	var shown := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		var label := "seed %d" % seed_value
		if not game.predators.is_empty():
			shown += 1
			var region_id: int = game.predators.keys()[0]
			var kind: Dictionary = game.predator_kinds[game.predators[region_id]["kind"]]
			board.region_tapped.emit(region_id)
			await Phone.lay_out()
			var info: String = screen.get_node("%Info").text
			assert_true(info.contains(kind["name"]), "%s: %s" % [label, info])
			var weights: Dictionary = game.weights_of(region_id)
			var stats := Bond.species_stats(game)
			var escape := StatScore.heaviest_text(stats, StatScore.PREDATOR, weights)
			assert_true(info.contains("Escape by: %s" % escape), info)
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		phone.free()
	assert_true(shown > 0, "some seed has predators to show")


## The tree marks the traits that open closed ground, and their sheet names that ground.
# Old tree: goes with its code
func test_the_tree_screen_marks_the_traits_that_open_new_ground_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var canvas: Control = screen.get_node("%Canvas")
		var marked := 0
		for entry: Dictionary in game.tree:
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			var mark: Control = canvas.get_node(NodePath(entry["id"])).get_node("Ground")
			var opens: bool = not game.opens_ground(entry["id"]).is_empty()
			assert_eq(mark.visible, opens, label)
			if opens and entry["tier"] == 1:
				marked += 1
				(canvas.get_node(NodePath(entry["id"])) as Button).pressed.emit()
				var text: String = screen.get_node("%SheetColumn").all_text()
				var ground := "Opens %s" % ", ".join(game.opens_ground(entry["id"]))
				assert_true(text.contains(ground), "%s: %s" % [label, text])
		assert_true(marked > 0, "seed %d marks no tier 1 trait" % seed_value)
		phone.free()


## The History panel with the longest story of SEEDS seeds after BOOK_TURNS scripted turns.
func test_the_history_panel_with_the_longest_story_fits_a_phone() -> void:
	var longest_seed := -1
	var longest_length := -1
	for seed_value: int in SEEDS:
		var game := PlayedGames.book_game(seed_value, seed_value % 2 == 0)
		var beats: Array[Dictionary] = []
		beats.assign(
			game.narration.record.filter(
				func(entry: Dictionary) -> bool: return entry["kind"] == Narration.RECORD_BEAT
			)
		)
		var length := Narration.text_of(beats).length()
		if length > longest_length:
			longest_length = length
			longest_seed = seed_value
	# A map screen runs turns, so it gets a game of its own, played as the shared one.
	var longest := GameState.new_game(longest_seed, longest_seed % 2 == 0)
	for turn: int in BOOK_TURNS:
		if longest.populations.is_empty():
			break
		ScriptedPlay.play_turn(longest)
	var phone := Phone.open(
		MapScreenScene, func(screen: Control) -> void: screen.start_with(longest)
	)
	var screen := Phone.screen_of(phone)
	screen.get_node("%HistoryButton").pressed.emit()
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	var label := "seed %d, %d characters" % [longest.world_seed, longest_length]
	assert_true(screen.get_node("HistoryPanel").visible, label)
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
	phone.free()


## The Voice panel open over the map screen, at the highest speed, on a device with 27
## English voices, as the owner's iPhone has.
func test_the_voice_panel_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	var speaker: Node = screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD).speaker
	var device_voices: Callable = speaker.list_voices
	speaker.list_voices = func() -> Array[Dictionary]:
		var voices: Array[Dictionary] = []
		for index: int in 27:
			var name_of := "Made-up voice %d with a name much, much too long to fit on a phone"
			voices.append({"id": "voice-%d" % index, "name": name_of % index})
		return voices
	screen.get_node("%VoiceButton").pressed.emit()
	speaker.list_voices = device_voices
	var list := screen.get_node("VoicePanel").find_child("VoiceList", true, false) as OptionButton
	assert_eq(list.item_count, 28, "Default and every voice")
	assert_true(list.get_popup().max_size.y <= Phone.SIZE.y, "the open list scrolls on screen")
	# Without the signal, so the test does not save over the game's settings.
	var slider := screen.get_node("VoicePanel").find_child("SpeedSlider", true, false) as HSlider
	slider.set_value_no_signal(1.5)
	await Phone.lay_out()
	assert_true(screen.get_node("VoicePanel").visible, "open")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()


## Each page of the intro, opened from the map screen, scrolled to its end.
func test_every_page_of_the_intro_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	screen.get_node("%IntroButton").pressed.emit()
	var intro: Control = screen.get_node("IntroPanel")
	var scroll: ScrollContainer = intro.find_child("IntroScroll", true, false)
	var next: Button = intro.find_child("IntroNextButton", true, false)
	for page: int in IntroPanel.PAGES.size():
		await Phone.lay_out()
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		await Phone.lay_out()
		var label := "page %d" % (page + 1)
		assert_eq(intro.page, page, label)
		assert_true(intro.visible, label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		for button: String in ["IntroSkipButton", "IntroNextButton"]:
			var shown: Button = intro.find_child(button, true, false)
			assert_true(shown.is_visible_in_tree(), "%s: %s" % [label, button])
			assert_true(shown.size.y >= TAP_HEIGHT, "%s: %s" % [label, button])
		if page + 1 < IntroPanel.PAGES.size():
			next.pressed.emit()
	phone.free()


## The burger menu open below the top bar, with its three entries.
func test_the_map_screen_with_the_burger_menu_open_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%BurgerButton").pressed.emit()
	await Phone.lay_out()
	var menu: Control = screen.get_node("%BurgerMenu")
	assert_true(menu.visible, "open")
	assert_eq(Phone.problems(phone), [] as Array[String])
	var burger: Rect2 = screen.get_node("%BurgerButton").get_global_rect()
	assert_true(menu.get_global_rect().end.x <= burger.position.x, "beside its button")
	assert_true(not menu.get_global_rect().intersects(burger), "not on its button")
	phone.free()


func test_the_question_before_a_losing_attack_fits_a_phone() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	board.region_tapped.emit(FightGame.RIVAL_REGION)
	await Phone.lay_out()
	assert_eq(Phone.problems(phone), [] as Array[String], "the menu on the attack")
	var fight: Button = screen.get_node("%FightChoice")
	assert_true(fight.is_visible_in_tree(), "Fight shows on the rival's hex")
	assert_eq(fight.text.split("\n").size(), 3, "Fight and two lines of detail")
	assert_eq(fight.autowrap_mode, TextServer.AUTOWRAP_OFF, "no line wraps into a third")
	var fight_height: float = fight.size.y
	assert_true(fight_height >= Phone.MIN_TAP_HEIGHT, "Fight is %.0f high" % fight_height)
	fight.pressed.emit()
	await Phone.lay_out()
	assert_true(screen.get_node("%AttackConfirm").visible, "open")
	assert_eq(Phone.problems(phone), [] as Array[String])
	for button: String in ["%AttackButton", "%CancelAttackButton"]:
		var height: float = screen.get_node(button).size.y
		assert_true(height >= Phone.MIN_TAP_HEIGHT, "%s is %.0f high" % [button, height])
	phone.free()


## The line after a lost attack, with the longest biome name and a long rival name: it
## wraps, and every line of it shows.
func test_the_line_after_a_lost_attack_fits_a_phone() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	game.rivals[0]["name"] = "Longest-Named Wandering Testlings of the Far Spires"
	var longest: String = game.opened_by.keys()[0]
	for biome: String in game.opened_by:
		if game.biome_name(biome).length() > game.biome_name(longest).length():
			longest = biome
	game.region_map.regions[FightGame.RIVAL_REGION]["biome"] = longest
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	board.region_tapped.emit(FightGame.RIVAL_REGION)
	screen.get_node("%FightChoice").pressed.emit()
	screen.get_node("%AttackButton").pressed.emit()
	await Phone.lay_out()
	var news: Label = screen.get_node("%FightNews")
	assert_true(news.visible, "the line shows")
	assert_true(news.text.contains(game.biome_name(longest)), news.text)
	var breaks: int = news.text.split("\n").size()
	assert_true(news.get_line_count() > breaks, "the long line wraps")
	assert_eq(news.get_visible_line_count(), news.get_line_count(), "no line is cut off")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


## The Species sheet open over the map screen, scrolled to its top and to its end, with
## the description and all eight stats reachable, with a bond line for every rival.
# Old tree: goes with its code
func test_the_species_sheet_fits_a_phone() -> void:
	var game := GameState.new_game(42, true, false)
	for index: int in game.rivals.size():
		game.bond.turns[index] = Bond.BOND_TURNS
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	await _press(screen, "%TopBar", FullScreenSheet.FADE_SECONDS)
	var scroll: ScrollContainer = screen.find_child("SpeciesScroll", true, false)
	var list := scroll.get_child(0)
	assert_eq(list.get_child_count(), 10, "the picture, the description and eight stats")
	assert_eq(list.get_child(0).name, &"Creature", "the picture on top")
	assert_eq(list.get_child(1).name, &"About", "the description over the stats")
	for row: Node in list.get_children().slice(2, 10):
		var value: Control = row.find_child("Value", true, false)
		var stat_name: Control = row.find_child("Name", true, false)
		assert_true(
			value.get_global_rect().end.x <= stat_name.get_global_rect().position.x,
			"%s: the value lies left of the name" % row.name
		)
	await _expect_fit_scrolled_to_both_ends(phone, scroll)
	phone.free()


## On the three trees, the sheet's page of a group, with a tab for each group, fits a phone.
func test_the_species_sheet_of_the_three_trees_fits_a_phone() -> void:
	var game := GameState.new_game(42, true, true)
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			game.populations[region["id"]] = 1000
			break
	game.three.sync_groups(game)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	await _press(screen, "%TopBar", FullScreenSheet.FADE_SECONDS)
	var scroll: ScrollContainer = screen.find_child("SpeciesScroll", true, false)
	var tabs: Array[Button] = screen.find_child("SpeciesSheet", true, false).group_tabs()
	assert_eq(tabs.size(), 2, "a tab for each group")
	for tab: Button in tabs:
		assert_true(tab.size.y >= TAP_HEIGHT, "%s can be tapped" % tab.text)
	await _expect_fit_scrolled_to_both_ends(phone, scroll)
	tabs[1].pressed.emit()
	await _expect_fit_scrolled_to_both_ends(phone, scroll)
	phone.free()


## On the three trees, the intro's page on evolving fits a phone.
func test_the_three_trees_page_of_the_intro_fits_a_phone() -> void:
	var game := GameState.new_game(42, true, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	screen.get_node("%IntroButton").pressed.emit()
	var intro: Control = screen.get_node("IntroPanel")
	while IntroPanel.PAGES[intro.page]["title"] != "Evolving":
		intro.find_child("IntroNextButton", true, false).pressed.emit()
	var text: Label = intro.find_child("IntroText", true, false)
	assert_true(text.text.contains(IntroPanel.THREE_TREES_TEXT), "the three trees' text")
	await _expect_fit_scrolled_to_both_ends(phone, intro.find_child("IntroScroll", true, false))
	phone.free()


## The Map guide open over the map screen, scrolled to its top and to its end.
func test_the_map_guide_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	screen.get_node("%LegendButton").pressed.emit()
	var panel: Control = screen.get_node("LegendPanel")
	assert_true(panel.visible, "open")
	await _expect_fit_scrolled_to_both_ends(phone, panel.find_child("LegendScroll", true, false))
	phone.free()


## Nothing reaches past the screen at the top and at the end of scroll, and its last row
## can be scrolled into view.
func _expect_fit_scrolled_to_both_ends(phone: SubViewport, scroll: ScrollContainer) -> void:
	await Phone.lay_out()
	for end: String in ["top", "bottom"]:
		if end == "bottom":
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await Phone.lay_out()
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [end, "; ".join(found.slice(0, 3))])
	var last: Control = scroll.get_child(0).get_children().back()
	assert_true(
		scroll.get_global_rect().grow(Phone.SLACK).encloses(last.get_global_rect()),
		"the last row can be scrolled into view"
	)


## The clock replaced the skip, and the instinct Spread and Move: none of their buttons is
## left. The four speed buttons lie on the screen in one row beside Evolve, and the three
## mood buttons in a row above it, each tall enough to tap.
func test_the_map_screens_speed_and_mood_buttons_fit_a_phone_and_the_old_ones_are_gone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	# Seed 42 opens on a choice, whose card hides the speeds and the moods.
	screen.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	for gone: String in ["EndTurnButton", "SkipVoiceButton", "SpreadChoice", "MoveChoice"]:
		assert_eq(screen.find_child(gone, true, false), null, "%s is gone" % gone)
	var visible_area := Rect2(0, 0, 720, 1280)
	var bar: Control = screen.get_node("%SpeedBar")
	var moods: Control = screen.get_node("%MoodButtons")
	assert_eq(bar.get_child_count(), 4, "Pause, 1×, 5× and 10×")
	assert_eq(moods.get_child_count(), 3, "Expand, Settle and Hold")
	for node: Node in bar.get_children() + moods.get_children():
		var button := node as Button
		assert_true(button.is_visible_in_tree(), button.name)
		assert_true(visible_area.encloses(button.get_global_rect()), button.name)
		assert_true(button.size.y >= Phone.MIN_TAP_HEIGHT, button.name)
		assert_true(button.size.x >= Phone.MIN_TAP_HEIGHT, "%s is wide enough" % button.name)
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()


## The longest book of SEEDS seeds after BOOK_TURNS scripted turns, scrolled to its end.
func test_the_book_screen_with_the_longest_book_fits_a_phone() -> void:
	var longest: RefCounted
	var longest_words := -1
	for seed_value: int in SEEDS:
		var game := _evolving_game(seed_value)
		var words := Book.word_count(Book.chapter_one(game))
		if words > longest_words:
			longest_words = words
			longest = game
	var phone := Phone.open(
		BookScreenScene, func(screen: Control) -> void: screen.start_with(longest)
	)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var scroll: ScrollContainer = screen.get_node("%BookScroll")
	assert_true(scroll.get_v_scroll_bar().max_value > scroll.size.y, "the book scrolls")
	var new_game: Control = screen.get_node("%NewGameButton")
	# Pages starts at the top of the scroll as the book opens.
	assert_true(new_game.position.y >= scroll.size.y, "New game lies below the visible part")
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await Phone.lay_out()
	var label := "seed %d, %d words" % [longest.world_seed, longest_words]
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
	assert_true(new_game.is_visible_in_tree(), label)
	assert_true(
		scroll.get_global_rect().encloses(new_game.get_global_rect()),
		"%s: New game shows at the end" % label
	)
	phone.free()


# Old tree: goes with its code
func test_the_tree_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value
		)


# Old tree: goes with its code
func test_the_tree_screen_with_five_tiers_and_90_traits_fits_a_phone() -> void:
	var game := GameState.new_game(42, true, false)
	game.tree = FiveTierTree.make()
	game.unlocked = [game.tree[0]["id"]] as Array[String]
	game.starting_count = 1
	await _expect_fit(
		TreeScreenScene, func(screen: Control) -> void: screen.start_with(game), "five tiers"
	)


## The tree screen of the three trees with nothing taken, with every tree at step 5 and a
## side branch on each step, and with an offer: on each tab, and with the card open.
func test_the_three_tree_screen_fits_a_phone() -> void:
	var games := {
		"nothing taken": ThreeTreeGames.fresh(),
		"all grown": ThreeTreeGames.grown(),
		"an offer": ThreeTreeGames.offered(),
	}
	for label: String in games:
		var game: RefCounted = games[label]
		for tab_id: String in ["body", "senses", "metabolism", "spark"]:
			await _expect_fit(
				ThreeTreeScreenScene,
				func(screen: Control) -> void: screen.start_with(game),
				"%s, %s" % [label, tab_id],
				func(screen: Control) -> void:
					screen.show_tab(tab_id)
					await Phone.lay_out()
			)
		await _expect_fit(
			ThreeTreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"%s, card open" % label,
			_open_three_tree_card
		)


## Taps the first pill of the tree shown and waits until the sheet has slid up.
func _open_three_tree_card(screen: Control) -> void:
	screen.show_tab("body")
	await Phone.lay_out()
	var first: Dictionary = screen.tree_model()[0]
	var look: Dictionary = first["held"] if not first["held"].is_empty() else first["choices"][0]
	screen.pill(look["id"]).pressed.emit()
	await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	await Phone.lay_out()


## The globe of the player's own planet, opened from the map's top bar. It scrolls only up
## and down, shows the five conditions before any scrolling, and its last biome row can be
## scrolled into view.
func test_the_globe_of_a_game_fits_a_phone() -> void:
	for seed_value: int in [5, 42, 777]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(GlobePreviewScene, func(s: Control) -> void: s.show_game(game))
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var scroll: ScrollContainer = screen.get_node("%Scroll")
		assert_eq(scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED)
		var conditions: Control = screen.get_node("%Conditions")
		assert_eq(conditions.get_child_count(), 5)
		var unscrolled := scroll.get_global_rect().encloses(conditions.get_global_rect())
		assert_true(unscrolled, "seed %d: the conditions need scrolling" % seed_value)
		await _expect_fit_scrolled_to_both_ends(phone, scroll)
		phone.free()


## The icon stands in the middle of the trait card, above the trait's centred name.
# Old tree: goes with its code
func test_the_icon_of_a_trait_card_is_centred() -> void:
	var game := GameState.new_game(42, true, false)
	var phone := Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var id: String = game.unlocked[0]
	(screen.get_node("%Canvas").get_node(NodePath(id)) as Button).pressed.emit()
	await Phone.lay_out()
	var icon: Control = screen.get_node("%KindIcon")
	var middle := icon.get_global_rect().get_center().x
	assert_true(absf(middle - Phone.SIZE.x / 2.0) <= 1.0, "icon at %s" % middle)
	phone.free()


## The moment after an evolve: the creature, the trait's name and "Tap to continue" lie on
## the screen, apart from each other.
# Old tree: goes with its code
func test_the_evolution_moment_fits_a_phone() -> void:
	var game := GameState.new_game(42, true, false)
	game.evolution_points = 100
	var id := ""
	for entry: Dictionary in game.tree:
		if id == "" and game.node_state(entry["id"]) == GameState.NodeState.CAN_UNLOCK:
			id = entry["id"]
	var phone := Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	(screen.get_node("%Canvas").get_node(NodePath(id)) as Button).pressed.emit()
	screen.get_node("%UnlockButton").pressed.emit()
	await _assert_moment_fits(screen.get_node("EvolutionMoment"))
	phone.free()


## The moment after a kept mutation lies over the whole map the same way.
# Old tree: goes with its code
func test_the_evolution_moment_over_the_map_fits_a_phone() -> void:
	var game := GameState.new_game(42, true, false)
	game.stay()
	OfferMutation.offer(game)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%FleeButton").pressed.emit()
	await _assert_moment_fits(screen.get_node("EvolutionMoment"))
	phone.free()


func _assert_moment_fits(moment: Control) -> void:
	moment.tap()
	await Phone.lay_out()
	var whole := Rect2(Vector2.ZERO, Vector2(Phone.SIZE))
	assert_eq(moment.get_global_rect(), whole, "the whole screen")
	var rects: Array[Rect2] = []
	for part: String in ["Stage", "TraitName", "Hint"]:
		var rect := (moment.get_node(part) as Control).get_global_rect()
		assert_true(whole.encloses(rect), "%s on the screen: %s" % [part, rect])
		assert_true(rect.size.x > 0.0 and rect.size.y > 0.0, part)
		for other: Rect2 in rects:
			assert_true(not rect.intersects(other), "%s apart from the rest" % part)
		rects.append(rect)
	assert_eq(rects[0].size.x, float(Phone.SIZE.x), "the creature as wide as the screen")


# Old tree: goes with its code
func test_the_tree_screen_with_its_sheet_open_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value,
			_open_sheet.bind(game.tree[0]["id"])
		)


# Old tree: goes with its code
func test_the_tree_screen_with_its_longest_trait_text_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, false)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value,
			_open_longest_sheet.bind(game)
		)


## Taps every trait, then the one whose sheet text is the longest, and waits until the
## sheet has slid up.
func _open_longest_sheet(screen: Control, game: RefCounted) -> void:
	var card: Control = screen.get_node("%SheetColumn")
	var longest := ""
	var longest_size := -1
	for entry: Dictionary in game.tree:
		(screen.get_node("%Canvas").get_node(NodePath(entry["id"])) as Button).pressed.emit()
		var text: String = card.all_text()
		if text.length() > longest_size:
			longest_size = text.length()
			longest = entry["id"]
	await _open_sheet(screen, longest)


## A new game played BOOK_TURNS turns by the scripted play, which also evolves the cheapest
## open step each turn, since the scripted play alone lets a species of the three trees die
## out at once and leaves a short book.
func _evolving_game(seed_value: int) -> RefCounted:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0)
	for turn: int in BOOK_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
		if game.mutation.waits(game):
			game.mutation.keep(game)
		var cheapest := {}
		for offer: Dictionary in game.three.open_now(game):
			if cheapest.is_empty() or offer["cost"] < cheapest["cost"]:
				cheapest = offer
		if not cheapest.is_empty():
			game.unlock(cheapest["id"], cheapest["biome"])
	return game


## Taps a trait and waits until the sheet has slid up.
func _open_sheet(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()
	await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	await Phone.lay_out()


## A game whose held region 0 has two events announced after the first turn, and a
## species with several traits, so Info on region 0 holds its longest reasons line.
func _game_with_two_events_on_the_held_region() -> RefCounted:
	var game := GameState.new_game(3, true)
	var unlocked: Array[String] = []
	for entry: Dictionary in game.tree.slice(0, 5):
		unlocked.append(entry["id"])
	game.unlocked = unlocked
	game.populations = {0: 10}
	game.events = [
		{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]},
		{"event_id": "quake", "start_turn": 4, "end_turn": 5, "regions": [0]},
	]
	return game


## after runs on the laid out screen before the check, and may await.
func _expect_fit(
	scene: PackedScene, setup: Callable, label: String, after: Callable = Callable()
) -> void:
	var phone := Phone.open(scene, setup)
	await Phone.lay_out()
	if after.is_valid():
		await after.call(Phone.screen_of(phone))
	var found := Phone.problems(phone)
	# The first few are enough to see what is wrong.
	assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
	phone.free()
