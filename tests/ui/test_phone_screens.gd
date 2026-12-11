# gdlint: disable=max-public-methods
## Every screen, on many seeds, as a phone shows it: nothing reaches past the screen,
## nothing needs a sideways scroll, every button is big enough to tap. A new screen gets
## a test here.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MainScene := preload("res://src/main.tscn")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const HistoryPanel := preload("res://src/game/history_panel.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const IntroPanel := preload("res://src/game/intro_panel.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")

const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const BookScreenScene := preload("res://src/story/book_screen.tscn")
const GlobePreviewScene := preload("res://src/render/globe_preview.tscn")
const Book := preload("res://src/story/book.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")

## Wild and mild seeds enough for every case here. A played game takes seconds, so more
## seeds make the suite slow without finding more.
const SEEDS := 6
const STORY_TURNS := 20
const BOOK_TURNS := 40
## About 48 dp on a typical phone, the least a thumb can tap.
const TAP_HEIGHT := 88.0


## Every visible button of every screen, each with its panels and menus open, at 720 x 1280.
func test_every_button_on_every_screen_is_tall_enough_to_tap() -> void:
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
			"after": _press.bind("%HistoryButton", HistoryPanel.SLIDE_SECONDS)
		},
		{
			"name": "species",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%SpeciesButton", SpeciesSheet.SLIDE_SECONDS)
		},
		{
			"name": "map guide",
			"scene": MapScreenScene,
			"setup": on_game,
			"after": _press.bind("%LegendButton", 0.0)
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
		phone.free()


func _end_turn(screen: Control) -> void:
	MapClock.run_skip(screen)


func _open_menu(screen: Control, game: RefCounted) -> void:
	var source: int = game.populations.keys()[0]
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(source)
	board.region_tapped.emit(game.region_map.regions[source]["neighbors"][0])
	assert_true(screen.get_node("%ActionMenu").visible, "the action menu opens")


func _press(screen: Control, button: String, slide_seconds: float) -> void:
	screen.get_node(button).pressed.emit()
	await screen.get_tree().create_timer(slide_seconds + 0.1).timeout


func test_the_debug_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var mild := seed_value % 2 == 0
		await _expect_fit(
			MainScene,
			func(screen: Control) -> void: screen.start_with(seed_value, mild),
			"seed %d" % seed_value
		)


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
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			MapScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value,
			_select_home.bind(game)
		)


func _select_home(screen: Control, game: RefCounted) -> void:
	screen.get_node("%Board").region_tapped.emit(game.start_region)
	assert_true(screen.get_node("%WayOutHint").visible, "the way-out hint shows")
	await Phone.lay_out()


## After a turn the survival line, the news and a hint all show at once.
func test_the_map_screen_with_a_hint_fits_a_phone() -> void:
	var hinted := 0
	# Seed 42 has an announced event after its first turn, so a hint shows.
	for seed_value: int in range(SEEDS) + [42]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		MapClock.run_skip(screen)
		await Phone.lay_out()
		var news: Label = screen.get_node("%EventNews")
		var label := "seed %d" % seed_value
		assert_true(screen.get_node("%Survival").visible, label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		if news.visible and not TurnHint.text(game).is_empty():
			hinted += 1
		phone.free()
	assert_true(hinted > 0, "no seed showed a hint")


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
		# Ended on the screen, so the news shows beside the story.
		MapClock.run_skip(screen)
		assert_true(screen.get_node("%StoryStrip").visible, "seed %d" % seed_value)
		await Phone.lay_out()
		var label := "seed %d, turn %d" % [seed_value, longest_turn]
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(_hexes_under_the_story(screen, game), [] as Array[int], label)
		phone.free()
	assert_true(shown > 0, "no seed told a story")


## The info box gives up height only to a long story: on a turn with a short one, or none,
## it keeps its full height, so the fit above cannot come from shrinking it for everyone.
func test_the_map_screens_info_box_keeps_its_height_beside_a_short_story() -> void:
	for turns: int in [0, 1]:
		var game := GameState.new_game(42, true)
		for turn: int in turns:
			ScriptedPlay.play_turn(game)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		await Phone.lay_out()
		var label := "seed 42, turn %d" % turns
		assert_eq(screen.get_node("%InfoScroll").size.y, screen.INFO_HEIGHT, label)
		phone.free()


## The first choice of each seed's scripted play, waiting on the map screen: its two
## answers in the story strip, which covers no hex, and the clock held.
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
		assert_true(screen.get_node("%ChoiceButtons").visible, label)
		assert_true(not screen.clock_runs(), label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(_hexes_under_the_story(screen, game), [] as Array[int], label)
		for button: String in ["%FleeButton", "%StayButton"]:
			assert_true((screen.get_node(button) as Control).size.y >= Phone.MIN_TAP_HEIGHT, label)
		phone.free()
	assert_true(shown > 0, "no seed handed a choice")


## A mutation waiting on the map screen of each seed, after its opening story: the passage
## and its two answers fit, and the clock is held.
func test_the_map_screen_with_a_mutation_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		game.stay()
		OfferMutation.offer(game)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		await Phone.lay_out()
		var label := "seed %d" % seed_value
		assert_true(screen.get_node("%ChoiceButtons").visible, label)
		assert_true(not screen.clock_runs(), label)
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		assert_eq(_hexes_under_the_story(screen, game), [] as Array[int], label)
		phone.free()


## The regions whose hex the story strip covers, even in part.
func _hexes_under_the_story(screen: Control, game: RefCounted) -> Array[int]:
	var board: Control = screen.get_node("%Board")
	var strip: Rect2 = (screen.get_node("%StoryStrip") as Control).get_global_rect()
	var covered: Array[int] = []
	for region_id: int in game.region_map.regions.size():
		var hex: Rect2 = board.hex_rect(region_id)
		hex.position += board.global_position
		if hex.intersects(strip):
			covered.append(region_id)
	return covered


## The number of scripted turns after which the narrator's text is the longest, or 0
## when it tells nothing.
func _longest_story_turn(seed_value: int) -> int:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0)
	var best_turn := 0
	var best_length := 0
	for turn: int in range(1, STORY_TURNS + 1):
		ScriptedPlay.play_turn(game)
		var length := Narration.text_of(game.last_story).length()
		if length > best_length:
			best_length = length
			best_turn = turn
	return best_turn


## A coming event's warning shows under the story box, and the board starts right under
## the top bar.
func test_the_map_screen_with_a_warning_fits_a_phone_and_shows_it_below_the_story() -> void:
	var game := _game_with_two_events_on_the_held_region()
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	MapClock.run_skip(screen)
	await Phone.lay_out()
	var banners: Control = screen.get_node("%EventBanners")
	assert_true(banners.get_child_count() > 0, "a warning shows")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	var top_bar: Control = screen.get_node("%BurgerButton").get_parent()
	var board: Control = screen.get_node("%Board")
	var story: Control = screen.get_node("%StoryStrip")
	var gap: float = board.global_position.y - top_bar.get_global_rect().end.y
	assert_true(gap <= 8.0, "the board starts under the top bar, gap %s" % gap)
	assert_true(banners.global_position.y >= board.get_global_rect().end.y, "below the board")
	if story.visible:
		assert_true(banners.global_position.y >= story.get_global_rect().end.y, "below the story")
	phone.free()


## The fullest map screen: after a turn, with news and a hint, Info on any tapped region.
## Info keeps its height, so a tap moves neither the board nor the buttons below it.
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
		MapClock.run_skip(screen)
		if game == games[0]:
			assert_eq(screen.get_node("%EventBanners").get_child_count(), 2, "two banners")
			assert_true(not TurnHint.text(game).is_empty(), "a hint in the news")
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
		var top_bar: Control = screen.get_node("%Turn").get_parent().get_parent().get_parent()
		for target: int in game.region_map.regions.size():
			var source: int = game.region_map.regions[target]["neighbors"][0]
			game.populations = {source: 10}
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
	var choice: Button = screen.get_node("%SpreadChoice")
	var info: RichTextLabel = screen.get_node("%Info")
	var panel := menu.get_theme_stylebox("panel") as StyleBoxFlat
	assert_true(panel != null, "the menu has a flat panel")
	assert_eq(panel.bg_color.a, 1.0, "the menu background is opaque")
	var screen_color: Color = ProjectSettings.get_setting(
		"rendering/environment/defaults/default_clear_color"
	)
	var info_contrast := _contrast(info.get_theme_color("default_color"), screen_color)
	var behind := _behind_disabled(choice, panel.bg_color)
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
	var box := button.get_theme_stylebox("disabled") as StyleBoxFlat
	if box == null:
		return panel_color
	return panel_color.blend(box.bg_color)


## The WCAG contrast ratio of two colors, from 1 to 21.
static func _contrast(a: Color, b: Color) -> float:
	var light := maxf(_luminance(a), _luminance(b))
	var dark := minf(_luminance(a), _luminance(b))
	return (light + 0.05) / (dark + 0.05)


static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## A new game shows every region but the first as closed; a tap on a closed neighbor names
## the traits that open it, in Info and in the action menu, and the screen still fits.
func test_the_map_screen_shows_closed_regions_and_their_openers_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		var label := "seed %d" % seed_value
		var start: int = game.start_region
		assert_eq(board.closed.size(), game.region_map.regions.size() - 1, label)
		assert_true(not board.closed.has(start), "%s: the first region is open" % label)
		var neighbor: int = game.region_map.regions[start]["neighbors"][0]
		var openers: String = ", ".join(game.openers_of(neighbor))
		board.region_tapped.emit(start)
		board.region_tapped.emit(neighbor)
		await Phone.lay_out()
		var info: String = screen.get_node("%Info").text
		assert_true(info.contains("Opened by: %s" % openers), "%s: %s" % [label, info])
		var spread: Button = screen.get_node("%SpreadChoice")
		var move: Button = screen.get_node("%MoveChoice")
		assert_true(spread.disabled and move.disabled, label)
		var needs: String = "needs %s" % game.openers_of(neighbor)[0]
		assert_true(spread.text.contains(needs), "%s: %s" % [label, spread.text])
		assert_true(move.text.contains(needs), "%s: %s" % [label, move.text])
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		phone.free()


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


## Every region with predators shows a badge with their number inside its hex and on the
## screen, and a tap on it names them and what protects against them.
func test_the_map_screen_shows_predators_and_their_protections_on_a_phone() -> void:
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
		var visible := Rect2(Vector2.ZERO, Vector2(Phone.SIZE))
		assert_eq(board.predators.size(), game.predators.size(), label)
		for region_id: int in game.predators:
			assert_eq(board.predators[region_id], game.predators[region_id]["count"], label)
			var badge: Rect2 = board.predator_rect(region_id)
			assert_true(board.hex_rect(region_id).encloses(badge), "%s: in its hex" % label)
			badge.position += board.global_position
			assert_true(visible.encloses(badge), "%s: badge %s on screen" % [label, badge])
			shown += 1
		if not game.predators.is_empty():
			var region_id: int = game.predators.keys()[0]
			var kind: Dictionary = game.predator_kinds[game.predators[region_id]["kind"]]
			board.region_tapped.emit(region_id)
			await Phone.lay_out()
			var info: String = screen.get_node("%Info").text
			assert_true(info.contains(kind["name"]), "%s: %s" % [label, info])
			assert_true(info.contains("Protects") or info.contains("Nothing"), info)
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		phone.free()
	assert_true(shown > 0, "some seed has predators to show")


## The tree marks the traits that open closed ground, and their sheet names that ground.
func test_the_tree_screen_marks_the_traits_that_open_new_ground_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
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
				var lines: Array[String] = screen.worth_lines(entry["id"])
				var ground := "Opens new ground: %s." % ", ".join(game.opens_ground(entry["id"]))
				assert_true(lines.has(ground), "%s: %s" % [label, lines])
		assert_true(marked > 0, "seed %d marks no tier 1 trait" % seed_value)
		phone.free()


## The History panel with the longest story of SEEDS seeds after BOOK_TURNS scripted turns.
func test_the_history_panel_with_the_longest_story_fits_a_phone() -> void:
	var longest: RefCounted
	var longest_length := -1
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in BOOK_TURNS:
			if game.populations.is_empty():
				break
			ScriptedPlay.play_turn(game)
		var beats: Array[Dictionary] = []
		beats.assign(
			game.narration.record.filter(
				func(entry: Dictionary) -> bool: return entry["kind"] == Narration.RECORD_BEAT
			)
		)
		var length := Narration.text_of(beats).length()
		if length > longest_length:
			longest_length = length
			longest = game
	var phone := Phone.open(
		MapScreenScene, func(screen: Control) -> void: screen.start_with(longest)
	)
	var screen := Phone.screen_of(phone)
	screen.get_node("%HistoryButton").pressed.emit()
	await screen.get_tree().create_timer(HistoryPanel.SLIDE_SECONDS + 0.1).timeout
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


## While History, Species or Voice is open, an opaque sheet covers the whole screen, so
## nothing of the map shows through its text. The Voice slider has a visible track across
## the screen's width, and its switch is as large as a button.
func test_the_history_species_and_voice_sheets_cover_the_whole_screen_opaquely() -> void:
	var game := GameState.new_game(42, true)
	var buttons := {
		"HistoryPanel": "%HistoryButton",
		"SpeciesSheet": "%SpeciesButton",
		"VoicePanel": "%VoiceButton"
	}
	for panel_name: String in buttons:
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		await _press(screen, buttons[panel_name], HistoryPanel.SLIDE_SECONDS)
		await Phone.lay_out()
		var sheet: Control = screen.get_node(panel_name).get_node("Sheet")
		assert_true(sheet.is_visible_in_tree(), panel_name)
		var area := sheet.get_global_rect()
		assert_eq(
			Rect2i(area.position.round(), area.size.round()), Rect2i(Vector2i.ZERO, Phone.SIZE)
		)
		var style := sheet.get_theme_stylebox("panel") as StyleBoxFlat
		assert_true(style != null and style.draw_center, "%s has a filled panel" % panel_name)
		assert_eq(style.bg_color.a, 1.0, "%s is opaque" % panel_name)
		if panel_name == "VoicePanel":
			_assert_the_voice_controls_are_easy_to_see(sheet)
		phone.free()


func _assert_the_voice_controls_are_easy_to_see(sheet: Control) -> void:
	var slider := sheet.find_child("SpeedSlider", true, false) as HSlider
	var track := slider.get_theme_stylebox("slider") as StyleBoxFlat
	assert_true(track != null and track.get_minimum_size().y >= 8, "a visible track")
	assert_true(track.bg_color.a == 1.0, "an opaque track")
	assert_true(slider.size.x >= Phone.SIZE.x * 0.9, "the slider is %d px wide" % slider.size.x)
	var toggle := sheet.find_child("VoiceToggle", true, false) as Control
	var close := sheet.find_child("CloseButton", true, false) as Control
	assert_true(toggle.size.x >= close.size.x and toggle.size.y >= close.size.y, "the switch")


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
	var bar: Control = screen.get_node("Margin/Column/TopBar")
	assert_true(menu.get_global_rect().position.y >= bar.get_global_rect().end.y, "below the bar")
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
	assert_true(news.get_line_count() > 1, "the long line wraps")
	assert_eq(news.get_visible_line_count(), news.get_line_count(), "no line is cut off")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


## The Species sheet open over the map screen, scrolled to its top and to its end, with
## all eight stats reachable.
func test_the_species_sheet_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	await _press(screen, "%SpeciesButton", SpeciesSheet.SLIDE_SECONDS)
	var scroll: ScrollContainer = screen.find_child("SpeciesScroll", true, false)
	assert_eq(scroll.get_child(0).get_child_count(), 8, "eight stats")
	await _expect_fit_scrolled_to_both_ends(phone, scroll)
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


## The clock replaced the skip: no skip button, and the four speed buttons lie on the
## screen in one row beside Evolve, each tall enough to tap.
func test_the_map_screens_speed_buttons_fit_a_phone_and_the_skip_is_gone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	for gone: String in ["EndTurnButton", "SkipVoiceButton"]:
		assert_eq(screen.find_child(gone, true, false), null, "%s is gone" % gone)
	var visible_area := Rect2(0, 0, 720, 1280)
	var bar: Control = screen.get_node("%SpeedBar")
	assert_eq(bar.get_child_count(), 4, "Pause, 1×, 2× and 4×")
	for node: Node in bar.get_children():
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
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in BOOK_TURNS:
			if game.populations.is_empty():
				break
			ScriptedPlay.play_turn(game)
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
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await Phone.lay_out()
	var label := "seed %d, %d words" % [longest.world_seed, longest_words]
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
	assert_true(screen.get_node("%NewGameButton").is_visible_in_tree(), label)
	phone.free()


func test_the_tree_screen_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value
		)


## The globe of the player's own planet, opened from the map's top bar.
func test_the_globe_of_a_game_fits_a_phone() -> void:
	for seed_value: int in [5, 42]:
		var game := GameState.new_game(seed_value, true)
		await _expect_fit(
			GlobePreviewScene,
			func(screen: Control) -> void: screen.show_game(game),
			"seed %d" % seed_value
		)


func test_the_tree_screen_shows_the_seed_of_life_as_its_root_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var label := "seed %d" % seed_value
		var canvas: Control = screen.get_node("%Canvas")
		var root: Button = canvas.get_node("seed_of_life")
		var scroll: Control = screen.get_node("%Scroll")
		assert_true(
			scroll.get_global_rect().encloses(root.get_global_rect()), "%s: root in view" % label
		)
		for entry: Dictionary in game.tree:
			var other: Button = canvas.get_node(NodePath(entry["id"]))
			assert_true(
				other.position.x >= root.position.x,
				"%s: %s left of the root" % [label, entry["id"]]
			)
			assert_true(
				other.position.y >= root.position.y, "%s: %s above the root" % [label, entry["id"]]
			)
		phone.free()


func test_the_tree_screen_with_its_sheet_open_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value,
			_open_sheet.bind(game.tree[0]["id"])
		)


func test_the_tree_screen_with_its_longest_trait_text_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		await _expect_fit(
			TreeScreenScene,
			func(screen: Control) -> void: screen.start_with(game),
			"seed %d" % seed_value,
			_open_longest_sheet.bind(game)
		)


## Taps every trait, then the one whose sheet text is the longest, and waits until the
## sheet has slid up.
func _open_longest_sheet(screen: Control, game: RefCounted) -> void:
	var details: RichTextLabel = screen.get_node("%Details")
	var longest := ""
	var longest_size := -1
	for entry: Dictionary in game.tree:
		(screen.get_node("%Canvas").get_node(NodePath(entry["id"])) as Button).pressed.emit()
		if details.get_parsed_text().length() > longest_size:
			longest_size = details.get_parsed_text().length()
			longest = entry["id"]
	await _open_sheet(screen, longest)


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
