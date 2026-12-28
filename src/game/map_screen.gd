# gdlint: disable=max-file-lines
## The main screen of chapter 1: the region map, where the species' instinct spreads it
## from hex to hex while time runs on the game clock. The player steers it with a mood,
## Expand, Settle or Hold, and a heading: tap a free hex for a menu with Head here. The
## speed buttons pause time or run it at 1×, 5× or 10×. Tap a populated hex to select it,
## then a rival's hex next to it for a menu with Fight. Tapping any hex tells why it is
## good or bad for the species.
extends Control

const GameState := preload("res://src/game/game_state.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const EventInfo := preload("res://src/game/event_info.gd")
const RegionInfo := preload("res://src/game/region_info.gd")
const ShrinkInfo := preload("res://src/game/shrink_info.gd")
const Sparks := preload("res://src/game/sparks.gd")
const BoardMarks := preload("res://src/game/board_marks.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const FightRule := preload("res://src/game/fight_rule.gd")
const Niche := preload("res://src/game/niche.gd")
const HistoryPanel := preload("res://src/game/history_panel.gd")
const ChoiceAnswers := preload("res://src/game/choice_answers.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const EventBanner := preload("res://src/game/event_banner.gd")
const Narration := preload("res://src/story/narration.gd")
const WebTestHook := preload("res://src/ui/web_test_hook.gd")
const PhoneUpright := preload("res://src/ui/phone_upright.gd")
const VoicePanel := preload("res://src/game/voice_panel.gd")
const LegendPanel := preload("res://src/game/legend_panel.gd")
const HintPanel := preload("res://src/game/hint_panel.gd")
const FightNews := preload("res://src/game/fight_news.gd")
const EndPanel := preload("res://src/game/end_panel.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const IntroPanel := preload("res://src/game/intro_panel.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const ClockSettings := preload("res://src/game/clock_settings.gd")
const PartTreeSetting := preload("res://src/game/part_tree_setting.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const StoryFade := preload("res://src/game/story_fade.gd")
const VOICE_AUTOLOAD := "Voice"
## The menu's reason for a closed land that no step of the trees gets the species to.
const CLOSED_NO_WAY := "no way there yet"
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const PointFly := preload("res://src/ui/point_fly.gd")
const TapGuard := preload("res://src/ui/tap_guard.gd")
const CLOCK_META := GameClock.META
## The most real time one frame passes on. A phone that wakes, or a browser tab that comes
## back, sends one long frame, and the years it missed are not played at once.
const MAX_FRAME_SECONDS := 0.25
## Each speed button's node name and text.
const SPEED_BUTTONS := {
	GameClock.SPEED_PAUSED: {"name": "PauseButton", "text": "Pause"},
	GameClock.SPEED_1X: {"name": "Speed1Button", "text": "1×"},
	GameClock.SPEED_5X: {"name": "Speed5Button", "text": "5×"},
	GameClock.SPEED_10X: {"name": "Speed10Button", "text": "10×"},
}
## The 88 px a thumb needs, about 48 dp on a phone.
const TAP_SIZE := 88
const NEWS_FADE_SECONDS := 0.5
## The info box's greatest height. A longer text scrolls, so it stays reachable.
const INFO_HEIGHT := 160.0
# Loaded on press, not preloaded: the debug screen loads this scene too, and two preloads
# would form a cycle.
const DEBUG_SCREEN_PATH := "res://src/main.tscn"
## The game plays the three trees: research/concept.md, "Evolution: three trees".
const THREE_TREE_SCREEN_PATH := "res://src/game/three_tree_screen.tscn"
const PART_TREE_SCREEN_PATH := "res://src/game/part_tree_screen.tscn"
const GLOBE_SCREEN_PATH := "res://src/render/globe_preview.tscn"
const BOOK_SCREEN_PATH := "res://src/story/book_screen.tscn"
## The first game plays the seed's own planet, softened, while the player learns.
const FIRST_GAME_MILD := true
## The look of a choice that costs the species dearly, such as an attack it would lose.
const WARNING_STYLE := preload("res://src/ui/warning_button.tres")
const WARNING_STATES: Array[StringName] = [&"normal", &"hover", &"pressed"]
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const MapGlass := preload("res://src/game/map_glass.gd")
const Instinct := preload("res://src/game/instinct.gd")
const EvolutionMoment := preload("res://src/game/evolution_moment.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const GameReport := preload("res://src/game/game_report.gd")
const FrameLog := preload("res://src/ui/frame_log.gd")
## Each mood button's node name and text, in the order they stand.
const MOOD_BUTTONS := {
	Instinct.EXPAND: {"name": "ExpandButton", "text": "Expand"},
	Instinct.SETTLE: {"name": "SettleButton", "text": "Settle"},
	Instinct.HOLD: {"name": "HoldButton", "text": "Hold"},
}
const HEAD_TEXT := "Head here"
const STOP_HEADING_TEXT := "Stop heading"

## The file that remembers whether the player has seen the intro. Set it before the
## screen enters the tree.
var intro_settings_path := IntroPanel.SETTINGS_PATH
## The file that holds the clock's pace from the Debug screen. Set it before the screen
## enters the tree.
var clock_settings_path := ClockSettings.DEFAULT_PATH

var _game: RefCounted
var _clock: RefCounted
## Speed → its button.
var _speed_buttons: Dictionary = {}
## The populations the board was last given by the clock.
var _shown: Dictionary = {}
## How many of game.contact.fights FightNews has told.
var _fights_told := 0
## Region id → the latest fight there in this stretch of time, which a tap on its marked
## hex tells in the info box.
var _marked_fights: Dictionary = {}
## The game.story.count of the passage the story strip shows.
var _story_shown := 0
## The species' hex a fight starts from and the way-out hint speaks about, or -1.
var _selected := -1
## The hex that pops out of the board, or -1. Any tapped hex lifts, not only the species'.
var _lifted := -1
## The hex the action menu acts on, or -1 when the menu is closed: a rival's neighbor of
## _selected to fight, or a free hex to head for.
var _target := -1
## Each biome of data/biomes.json by its id, for its name and its line in a tapped hex's info.
var _biomes: Dictionary = {}
var _history: Control
var _species_sheet: Control
var _voice_panel: Control
var _legend: Control
var _hints: Control
var _intro: Control
## The trait the way-out hint names, or "" while it is hidden.
var _way_out_trait := ""
## The tree screen while it lies open over the map, or null.
var _tree_screen: Control
## The globe page while it lies open over the map, else null.
var _globe_page: Control
## A choice waits for an answer. The clock waits too, also while the tree hides its card.
var _choice_waits := false
## The three-tree lines last seen, and the count of passages when they came.
var _three_lines: Array[Dictionary] = []
var _three_story := -1
## The points of each step on their way to the top bar.
var _point_fly: Control
var _info_glass: StyleBox = FullScreenSheet.strip_glass()
var _frame_log: Node

@onready var _story_fade: Node = StoryFade.new(%StoryStrip, NEWS_FADE_SECONDS, _voice)
@onready var _top_bar: Control = %TopBar
@onready var _board: Control = %Board
@onready var _info: RichTextLabel = %Info
@onready var _menu: PanelContainer = %ActionMenu
@onready var _burger_menu: PanelContainer = %BurgerMenu
@onready var _head_choice: Button = %HeadChoice
@onready var _fight_choice: Button = %FightChoice
@onready var _end_panel: EndPanel = %EndPanel


## Call before the screen enters the tree; without it the screen starts a new game.
func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	# Only the game the app starts on launch is a player's first. A game handed in by
	# another screen comes after one.
	var launched := _game == null
	if launched:
		# Picking a seed is not generation, so the global RNG is fine here: the world
		# itself still comes only from the seed. A browser test may ask for a fixed seed.
		var start_seed := WebTestHook.requested_seed()
		if start_seed == WebTestHook.NO_SEED:
			start_seed = randi()
		_game = GameState.new_game(
			start_seed, FIRST_GAME_MILD, PartTreeSetting.is_on(clock_settings_path)
		)
	PlanetPalette.apply_game(_game)
	# A dark dot, since the Evolve button under it is the yellow action fill.
	%EvolveBadge.get_theme_stylebox("panel").bg_color = PlanetPalette.current()["background"]
	_clock = GameClock.new(_game)
	add_child(_story_fade)
	if _game.has_meta(CLOCK_META):
		_clock.restore(_game.get_meta(CLOCK_META))
	_clock.years_per_second = ClockSettings.pace(clock_settings_path)
	_frame_log = FrameLog.new(_game)
	add_child(_frame_log)
	_fights_told = _game.contact.fights.size()
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		_biomes[biome["id"]] = biome
	_board.setup(_game.region_map, _game.world_seed, _game.planet)
	_board.focus(_home_region())
	# The panels are placed after this frame: then the home region moves into the clear area.
	get_tree().process_frame.connect(_board.focus.bind(_home_region()), CONNECT_ONE_SHOT)
	_board.region_tapped.connect(_on_region_tapped)
	DragScroll.attach(%InfoScroll)
	%InfoColumn.minimum_size_changed.connect(_fit_info_box)
	_float_on_board()
	_add_speed_buttons()
	_add_mood_buttons()
	%DebugButton.pressed.connect(_on_debug_pressed)
	_head_choice.pressed.connect(_on_head_pressed)
	_fight_choice.pressed.connect(_on_fight_pressed)
	for panel: Control in [
		%AttackConfirm.get_node("Center/Panel"), %ChoiceCard, %EndPanel.get_node("Center/Panel")
	]:
		var glass := FullScreenSheet.glass()
		glass.set_content_margin_all(FullScreenSheet.GAP)
		panel.add_theme_stylebox_override("panel", glass)
	%StoryStrip.add_theme_stylebox_override("panel", FullScreenSheet.strip_glass())
	%AttackButton.pressed.connect(_on_attack_confirmed)
	%CancelAttackButton.pressed.connect(_on_attack_cancelled)
	%EndBookButton.pressed.connect(_open_book)
	_end_panel.trait_tapped.connect(_open_tree)
	%EvolveButton.pressed.connect(_open_tree.bind(""))
	%WayOutHint.pressed.connect(func() -> void: _open_tree(_way_out_trait))
	%HistoryButton.pressed.connect(_on_history_pressed)
	%GlobeButton.pressed.connect(_on_globe_pressed)
	%FleeButton.pressed.connect(_on_choice_pressed.bind(ChoiceAnswers.first.bind(_game)))
	%StayButton.pressed.connect(_on_choice_pressed.bind(ChoiceAnswers.second.bind(_game)))
	# Last, so it lies above the menu and everything else.
	_history = HistoryPanel.new()
	add_child(_history)
	_history.region_chosen.connect(_show_region)
	_species_sheet = SpeciesSheet.new()
	add_child(_species_sheet)
	_top_bar.stats_pressed.connect(_on_stats_pressed)
	_voice_panel = VoicePanel.new()
	add_child(_voice_panel)
	%VoiceButton.pressed.connect(_on_voice_pressed)
	_legend = LegendPanel.new(_game.planet)
	add_child(_legend)
	_legend.show_rivals(_game.rivals)
	%LegendButton.pressed.connect(_toggle_cover.bind(_legend))
	_hints = HintPanel.new()
	add_child(_hints)
	%HintButton.pressed.connect(_toggle_cover.bind(_hints))
	_hints.line_chosen.connect(_on_hint_line_chosen)
	_hints.region_shown.connect(_show_region)
	_hints.tree_opened.connect(_open_tree.bind(""))
	# _toggle_cover hides every cover, this page too, before the Map guide opens.
	_hints.map_guide_chosen.connect(_toggle_cover.bind(_legend))
	_intro = IntroPanel.new(_game.planet)
	_intro.settings_path = intro_settings_path
	add_child(_intro)
	%IntroButton.pressed.connect(_toggle_cover.bind(_intro))
	%BurgerButton.pressed.connect(_on_burger_pressed)
	for entry: Button in [%HistoryButton, %IntroButton, %VoiceButton, %DebugButton]:
		entry.pressed.connect(_burger_menu.hide)
	FullScreenSheet.keep_below(%ValuesPanel, _covers())
	_point_fly = PointFly.new(_game, _board, _top_bar, _covers())
	$Margin.add_sibling(_point_fly)
	move_child(_intro, -1)
	if launched and not IntroPanel.was_seen(intro_settings_path):
		_intro.open()
	_show_game(false)
	_show_story()
	# Back from another screen, the player knows this story and does not say it again.
	_say(_game.last_story)
	if _game.populations.is_empty():
		_show_end()


## The next screen on this game picks the clock up where it stopped.
func _exit_tree() -> void:
	if _clock != null:
		_game.set_meta(CLOCK_META, _clock.saved())


func _process(delta: float) -> void:
	pass_time(minf(delta, MAX_FRAME_SECONDS))
	_board.time_flows = clock_runs()


## Runs the clock on by delta real seconds, and shows each inner step as it runs. Time
## stops for the rest of delta when something holds the clock, such as a choice the new
## turn opens.
func pass_time(delta: float) -> void:
	var left := delta
	while left > 0.0 and clock_runs():
		# At most one inner step a round, so a choice that opens stops the next one.
		var part := minf(left, _clock.seconds_per_step())
		left -= part
		var turn: int = _game.turn
		var steps: int = _game.last_steps.size()
		_clock.advance(part)
		if _game.turn != turn:
			_on_skip_ended()
			if not is_inside_tree():
				return
		elif _game.last_steps.size() != steps:
			_on_step_ran()
	_show_time()


## False while the player paused time, a choice waits for an answer (an event, a meeting,
## or the attack confirmation), the first-time intro or the creature over the whole screen
## is open, or a phone is held sideways on the web. No other panel or page holds it, such
## as the Species sheet itself, the history, globe or tree. A held clock goes on at its old
## speed once that ends. Once the species has died out and its skip has ended, the end
## panel shows and time never runs again. A species that dies at an inner step still lives
## out its skip.
func clock_runs() -> bool:
	if _clock.speed == GameClock.SPEED_PAUSED or PhoneUpright.is_sideways() or _end_panel.visible:
		return false
	if _choice_waits or %AttackConfirm.visible:
		return false
	return not _intro.visible and not _species_sheet.shows_full_view()


## The panels that cover the whole map, one at a time, their sheets below the top bar.
func _covers() -> Array[Control]:
	return [_history, _species_sheet, _voice_panel, _legend, _hints, _intro]


## Before a cover opens: the action menu and any other cover close.
func _make_room_for_cover() -> void:
	_target = -1
	_show_selection()
	for cover: Control in _covers():
		cover.hide()


## The board fills the screen, the rest floats on it as glass, and the board's clear_area,
## the part no panel covers, follows the panels.
func _float_on_board() -> void:
	var bars: Array[Control] = [%MoodBar, %SpeedBar.get_parent()]
	MapGlass.dress(_top_bar, %Rail, %ValuesPanel, bars)
	var fit_bottom := MapGlass.fit_bottom.bind(%Bottom, %Column)
	%Column.resized.connect(fit_bottom)
	for part: Control in [%TopLeft, %Rail, %Bottom, %FindSpot]:
		part.item_rect_changed.connect(_update_clear_area)
	_board.resized.connect(_update_clear_area)
	fit_bottom.call()


func _update_clear_area() -> void:
	_board.clear_area = MapGlass.clear_area(%TopLeft, %Rail, %Bottom, _board)
	_board.place_find_button(%FindSpot.get_global_rect().end - _board.global_position)
	_place_menu()


## The chosen speed is marked; the others are not.
func _add_speed_buttons() -> void:
	var group := ButtonGroup.new()
	# Square, so a thumb hits "1×" as easily as "Pause".
	var square := Vector2(TAP_SIZE, TAP_SIZE)
	for speed: int in GameClock.SPEEDS:
		var button := MapGlass.segment(%SpeedBar, SPEED_BUTTONS[speed], group, square)
		button.button_pressed = speed == _clock.speed
		button.pressed.connect(_on_speed_pressed.bind(speed))
		_speed_buttons[speed] = button


## The game's mood is marked; the others are not.
func _add_mood_buttons() -> void:
	var group := ButtonGroup.new()
	for mood: String in MOOD_BUTTONS:
		var button := MapGlass.segment(
			%MoodButtons, MOOD_BUTTONS[mood], group, Vector2(0, TAP_SIZE)
		)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.button_pressed = mood == _game.mood
		button.toggled.connect(_on_mood_toggled.bind(mood))


func _on_mood_toggled(on: bool, mood: String) -> void:
	if on:
		_game.set_mood(mood)


## Faster than 1×, the voice fades out; it speaks again from the next story at 1×.
func _on_speed_pressed(speed: int) -> void:
	_clock.speed = speed
	if speed > GameClock.SPEED_1X:
		_voice().fade_out()


## The voice speaks only at 1×. Faster, its lines would trail behind the time.
func _say(beats: Array[Dictionary]) -> void:
	if _clock.speed == GameClock.SPEED_1X:
		_voice().say(beats)


## The year now, and every population on the board on its way to the next inner step.
func _show_time() -> void:
	_top_bar.show_year(_game, _clock.years_into_skip())
	if _tree_screen != null:
		_tree_screen.show_time(_clock.years_into_skip())
	# A spread or move slides its numbers first.
	if _board.blend < 1.0:
		return
	var shown := {}
	for region_id: int in _game.populations:
		shown[region_id] = _clock.shown_population(region_id)
	if shown != _shown:
		_shown = shown
		_board.show_populations(shown, false)


## Rivals move and fights happen as a skip starts, on its first inner step.
func _on_step_ran() -> void:
	if _game.last_steps.size() == 1:
		_marked_fights.clear()
		_board.clear_fights()
		_show_new_fights()
	_forget_lost_selection()
	_top_bar.show_survival(_game)
	_board.show_rivals(_game.rivals)
	_board.show_shrinking(ShrinkInfo.shrinking(_game))
	_board.show_sparks(Sparks.shown(_game))
	_show_selection()
	_show_hints()
	_show_changes_on_tree()
	# A passage told at an inner step shows at once: a later one would replace it unseen.
	_show_new_story()
	_point_fly.fly_step()


## When the species dies out, the map stays and the end panel says so. When it wakes with
## the Spark of Mind, the book of the game opens at once in place of the map.
func _on_skip_ended() -> void:
	var new_story := _has_new_story()
	if new_story:
		_say(_game.last_story)
	if _game.populations.is_empty():
		_show_end()
		return
	if _game.chapter_done():
		_open_book()
		return
	_forget_lost_selection()
	_show_game(false)
	_point_fly.fly_step()
	_show_news()
	if new_story:
		_show_story()
	else:
		_show_choice()


## The end panel on the bare map: every page, menu and cover closes first, wherever the
## player was. The panel's button is the only way on, to the book.
func _show_end() -> void:
	if _tree_screen != null:
		_on_tree_closed()
	if _globe_page != null:
		_close_globe()
	_selected = -1
	_lifted = -1
	_target = -1
	_burger_menu.hide()
	%AttackConfirm.hide()
	for cover: Control in _covers():
		cover.hide()
	_show_game(false)
	%StoryStrip.hide()
	%ChoiceCard.hide()
	move_child(_end_panel, -1)
	_end_panel.show_for(_game)
	TapGuard.hold(%EndBookButton)


func _open_book() -> void:
	var book: Control = (load(BOOK_SCREEN_PATH) as PackedScene).instantiate()
	book.start_with(_game)
	ScreenSwap.replace(self, book)


func _has_new_story() -> bool:
	return _game.story.count != _story_shown


func _show_new_story() -> void:
	if _has_new_story():
		_show_story()
		_say(_game.last_story)


## A selected region the species lost is no longer selected.
func _forget_lost_selection() -> void:
	if _selected >= 0 and not _game.populations.has(_selected):
		_selected = -1
		_target = -1


## A tap outside an open menu closes it. A tap on another neighbor then opens the action
## menu there, since the board still gets the tap. A tap on the burger button is left to
## the button, which closes its menu itself.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed:
		return
	if _burger_menu.visible and not _taps(press, _burger_menu) and not _taps(press, %BurgerButton):
		_burger_menu.hide()
	if _menu.visible and not _taps(press, _menu):
		_target = -1
		_show_selection()


static func _taps(press: InputEventMouseButton, control: Control) -> bool:
	return control.get_global_rect().has_point(press.position)


## A tap on a spark only collects it; the next tap on the region opens it as always.
func _on_region_tapped(region_id: int) -> void:
	var spark_points: int = _game.collect_spark(region_id)
	if spark_points > 0:
		_show_game(false)
		_point_fly.fly_points(region_id, spark_points, PointFly.POINTS_SPARK)
		_info.text = "Spark collected: +%d evolution points." % spark_points
		return
	_target = -1
	if region_id == _lifted:
		_lifted = -1
		_selected = -1
	elif _selected >= 0 and _is_fight_target(region_id):
		_lifted = region_id
		_target = region_id
	else:
		_lifted = region_id
		_selected = region_id if _game.populations.has(region_id) else -1
		if _selected < 0 and (_is_free(region_id) or region_id == _game.heading):
			# The heading can always be stopped, even once a rival holds its hex.
			_target = region_id
	_show_selection()
	_info.text = RegionInfo.text(_game, _biomes, region_id)
	if _marked_fights.has(region_id):
		_info.text = "%s\n\n%s" % [FightNews.text(_game, _marked_fights[region_id]), _info.text]


func _on_history_pressed() -> void:
	_make_room_for_cover()
	_history.open(_game)


## Opens the Species sheet, or closes it when it is open.
func _on_stats_pressed() -> void:
	if _species_sheet.visible:
		_species_sheet.close()
		return
	_make_room_for_cover()
	_species_sheet.open(_game)


## The menu opens beside its button. An open cover closes first: the covers lie above the
## menu in the tree and would hide it.
func _on_burger_pressed() -> void:
	if _burger_menu.visible:
		_burger_menu.hide()
		return
	_make_room_for_cover()
	MapGlass.place_beside(_burger_menu, %BurgerButton, %ValuesPanel, self)
	_burger_menu.show()


func _on_voice_pressed() -> void:
	_make_room_for_cover()
	_voice_panel.open(_voice())


## Opens cover, such as the Map guide or the Hints, or closes it when it is open.
func _toggle_cover(cover: Control) -> void:
	if cover.visible:
		cover.close()
		return
	_make_room_for_cover()
	cover.open()


## The game's voice player, the autoload "Voice".
func _voice() -> Node:
	return get_tree().root.get_node(VOICE_AUTOLOAD)


## The region the map opens on: the start region while the species lives there, otherwise
## the first region it lives in.
func _home_region() -> int:
	if _game.populations.is_empty() or _game.populations.has(_game.start_region):
		return _game.start_region
	var ids: Array = _game.populations.keys()
	ids.sort()
	return ids[0]


## Lifts a region chosen in the history and tells about it, as a tap does, but opens no
## menu.
func _show_region(region_id: int) -> void:
	_target = -1
	_selected = region_id if _game.populations.has(region_id) else -1
	_lifted = region_id
	_board.focus(region_id)
	_show_selection()
	_info.text = RegionInfo.text(_game, _biomes, region_id)


## The tapped free hex becomes the heading, or the heading stops when it was one already.
func _on_head_pressed() -> void:
	_game.set_heading(GameState.NO_REGION if _target == _game.heading else _target)
	_target = -1
	_show_selection()


## A fight is the game's spread into the rival's hex.
func _on_spread_pressed() -> void:
	if _game.spread(_selected, _target):
		_selected = -1
		_lifted = -1
		_target = -1
		_show_game(true)
		_show_new_fights()
		# A fight can open or close the way out of the event's regions.
		_show_choice()
		# An action can tell a passage that opens a choice; the clock waits on it, so no
		# inner step comes to show it.
		_show_new_story()


## A fight is a spread into the rival's region. One the species would lose asks first,
## since all its attackers would die.
func _on_fight_pressed() -> void:
	if not _losing_attack():
		_on_spread_pressed()
		return
	%AttackQuestion.text = (
		"Attack the %s? All %s attackers will die."
		% [_game.rivals[_game.rival_at(_target)]["name"], GameState.grouped(_spreading())]
	)
	_menu.hide()
	%AttackConfirm.show()


func _on_attack_confirmed() -> void:
	%AttackConfirm.hide()
	_on_spread_pressed()


## Back to the menu on the same target, so the player can pick another.
func _on_attack_cancelled() -> void:
	%AttackConfirm.hide()
	_show_selection()


## answer is ChoiceAnswers.first or .second on the game. The story stays on screen,
## without the buttons.
## A kept mutation plays the evolution moment over the hidden map. The card waits under it,
## so the clock holds, until the moment closes and the answer shows.
func _on_choice_pressed(answer: Callable) -> void:
	var kept: String = _game.mutation.pending if _game.mutation.waits(_game) else ""
	var biome: String = _game.mutation.pending_biome
	var before: Variant = EvolutionMoment.before_of(_game, biome) if kept != "" else null
	if not answer.call():
		return
	if not _took(kept, biome):
		_show_answer()
		return
	_cover_map(true)
	var moment := EvolutionMoment.play_over(self, before, _game, kept, biome)
	moment.finished.connect(_cover_map.bind(false))
	moment.finished.connect(_show_answer)


## Whether the species holds kept now. On the three trees a kept mutation is a step of a
## path or an answer of the group in biome, and neither goes into game.unlocked.
func _took(kept: String, biome: String) -> bool:
	if kept == "":
		return false
	return GroupCreature.holds(_game, biome, kept)


func _show_answer() -> void:
	_selected = -1
	_lifted = -1
	_target = -1
	_legend.show_rivals(_game.rivals)
	_show_game(true)
	_show_new_fights()
	_show_choice()
	_show_new_story()


func _on_debug_pressed() -> void:
	# Taken before the Debug screen is built, so it shows the game and not the swap.
	var report := take_report()
	var screen: Control = (load(DEBUG_SCREEN_PATH) as PackedScene).instantiate()
	screen.start_with(_game.world_seed, _game.mild)
	screen.keep_game(_game)
	screen.keep_report(report)
	screen.clock_settings_path = clock_settings_path
	ScreenSwap.replace(self, screen)


## The state of the game and the device now, for a report on GitHub: see game_report.gd.
func take_report() -> Dictionary:
	var years: int = (_game.turn - 1) * GameState.SKIP_YEARS + floori(_clock.years_into_skip())
	return (
		GameReport
		. take(
			_game,
			{
				"year": years,
				"speed": _clock.speed,
				"zoom": _board.zoom_radius,
				"middle_hex": _board.region_at(_board.size / 2.0),
				"frames": _frame_log.stats(),
				"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"device": GameReport.device(),
				"build": GameReport.build(),
			}
		)
	)


## The globe opens over the map, not in its place, so the clock runs on while it is open.
func _on_globe_pressed() -> void:
	_make_room_for_cover()
	_globe_page = (load(GLOBE_SCREEN_PATH) as PackedScene).instantiate()
	_globe_page.show_game(_game)
	_globe_page.closed.connect(_close_globe)
	add_child(_globe_page)
	_point_fly.add_cover(_globe_page)
	move_child(_intro, -1)
	_cover_map(true)


func _close_globe() -> void:
	_cover_map(false)
	remove_child(_globe_page)
	_globe_page.queue_free()
	_globe_page = null


## The tree opens over the map, not in its place, so the clock runs on while the player
## chooses a trait. It hides a waiting choice's card. focus is the trait to tap, or "";
## biome the group to open on, or "" for the one it opens on by itself.
func _open_tree(focus: String, biome := "") -> void:
	_make_room_for_cover()
	# The tree reads the year from the clock's saved place as it opens.
	_game.set_meta(CLOCK_META, _clock.saved())
	# The old screen draws dealt paths only; a game of part trees has a screen of its own.
	var path := (
		PART_TREE_SCREEN_PATH if ThreeTreeGame.has_parts(_game.three) else THREE_TREE_SCREEN_PATH
	)
	_tree_screen = (load(path) as PackedScene).instantiate()
	_tree_screen.start_with(_game)
	if focus != "" or biome != "":
		_tree_screen.focus_on(focus, biome)
	_tree_screen.closed.connect(_on_tree_closed)
	add_child(_tree_screen)
	_point_fly.add_cover(_tree_screen)
	move_child(_intro, -1)
	%ChoiceCard.hide()
	_cover_map(true)


## The tree and the globe page hide the whole map, so Godot stops drawing it under them.
## The game still updates the hidden nodes. The map shows again before the cover goes, so
## no empty frame shows, and a Container that shows again lays itself out after a resize.
func _cover_map(covered: bool) -> void:
	$Margin.visible = not covered
	_board.visible = not covered


## The screen the player sees: the tree while it lies open over the map, else the map.
func shown_screen() -> Control:
	return _tree_screen if _tree_screen != null else self


## The map shows what the player evolved on the tree, such as land a trait opened. After
## the end, the end panel stays alone on the map.
func _on_tree_closed() -> void:
	_cover_map(false)
	remove_child(_tree_screen)
	_tree_screen.queue_free()
	_tree_screen = null
	_show_game(false)
	if _end_panel.visible:
		move_child(_end_panel, -1)
	else:
		_show_choice()


func _show_game(animate: bool) -> void:
	_top_bar.show_game(_game, _clock.years_into_skip())
	_point_fly.show_points()
	_board.show_populations(_game.populations, animate)
	_show_time()
	_board.show_rivals(_game.rivals)
	_board.show_shrinking(ShrinkInfo.shrinking(_game))
	_board.show_sparks(Sparks.shown(_game))
	_show_selection()
	_show_events()
	_show_hints()
	_show_changes_on_tree()


## The dot on Evolve while the species can unlock a trait, and the hints with their dot.
func _show_hints() -> void:
	var evolvable := TurnHint.can_evolve(_game)
	%EvolveBadge.visible = evolvable
	var danger := not TurnHint.Remedies.for_species(_game).is_empty()
	%HintDot.visible = danger or TurnHint.any(_game, evolvable)
	# The Hint button is glass, so its dot has the accent, or the warning of a shrinking hex.
	var dot_color: Color = _board.SHRINK_COLOR if danger else PlanetPalette.current()["accent"]
	%HintDot.get_theme_stylebox("panel").bg_color = dot_color
	_hints.show_game(_game)


## A line of "What's happening?" on a trait opens the tree on it, in the group of its
## "biome"; a "trait" of "" opens the tree as Evolve does. A line on a region opens its
## answer inside the page, which shows it on the map through region_shown.
func _on_hint_line_chosen(line: Dictionary) -> void:
	var target: Dictionary = line["target"]
	if target.has("trait"):
		_hints.close()
		_open_tree(target["trait"], target.get("biome", ""))


## The open tree shows the new EP, and which traits the species can afford now.
func _show_changes_on_tree() -> void:
	if _tree_screen != null:
		_tree_screen.show_changes(_clock.years_into_skip())


## A banner for each active and upcoming event, and their regions marked on the board.
func _show_events() -> void:
	var banners: VBoxContainer = %EventBanners
	for old: Node in banners.get_children():
		banners.remove_child(old)
		old.queue_free()
	var warned: Array[int] = []
	var struck: Array[int] = []
	for event: Dictionary in _game.active_at(_game.turn):
		var left: int = event["end_turn"] - _game.turn + 1
		_add_banner("%s: %s left" % [_event_name(event), GameState.years_text(left)], event)
		struck.append_array(event["regions"])
	for event: Dictionary in _game.upcoming(GameState.ANNOUNCE_TURNS):
		var wait: int = event["start_turn"] - _game.turn
		_add_banner("%s in about %s" % [_event_name(event), GameState.years_text(wait)], event)
		warned.append_array(BoardMarks.warned_regions(_game, event))
	_board.show_events(warned, struck)
	_board.show_weather(BoardMarks.weather(_game))
	_board.show_closed(BoardMarks.closed_regions(_game))
	_board.show_harsh(BoardMarks.harsh_regions(_game))


func _add_banner(text: String, event: Dictionary) -> void:
	var banner := EventBanner.build(text, _game.event_types[event["event_id"]]["modifiers"])
	banner.pressed.connect(func() -> void: _info.text = EventInfo.text(_game, event))
	%EventBanners.add_child(banner)


## What the last end_turn() started and ended, faded in with the board.
func _show_news() -> void:
	var lines: Array[String] = []
	for event: Dictionary in _game.events:
		if event["start_turn"] == _game.turn:
			lines.append("%s starts" % _event_name(event))
		elif event["end_turn"] == _game.turn - 1:
			lines.append("%s ends" % _event_name(event))
	if _game.last_survival_points > 0:
		lines.append("Survivors: +%d EP" % _game.last_survival_points)
	var news: Label = %EventNews
	news.text = "\n".join(lines)
	news.visible = not lines.is_empty()
	if news.visible and is_inside_tree():
		news.modulate.a = 0.0
		create_tween().tween_property(news, "modulate:a", 1.0, NEWS_FADE_SECONDS)


## A line on FightNews for each fight in game.contact.fights not told yet, and their hexes
## flashed and marked on the board. Without new fights it clears the line, so a line stays
## until the next action or the next skip's start. The marks stay until the next skip's
## start clears them.
func _show_new_fights() -> void:
	var lines: Array[String] = []
	var regions: Array[int] = []
	var fights: Array = _game.contact.fights
	for fight: Dictionary in fights.slice(_fights_told):
		lines.append(FightNews.text(_game, fight))
		regions.append(fight["region"])
		_marked_fights[fight["region"]] = fight
	_fights_told = fights.size()
	var news: Label = %FightNews
	news.text = "\n".join(lines)
	news.visible = not lines.is_empty()
	_board.show_fights(regions)


## The info box is only as tall as its text, up to INFO_HEIGHT; with nothing to say, 0.
func _fit_info_box() -> void:
	var most := 0.0 if _info.text.is_empty() and not %WayOutHint.visible else INFO_HEIGHT
	MapGlass.fit_scroll(%InfoScroll, _info_glass, most)


## The narrator's text of the last turn, faded in as the turn resolves. Its strip has its
## own row between the board and Info, so it never covers a hex. StoryFade fades it out.
func _show_story() -> void:
	_story_shown = _game.story.count
	%Story.text = Narration.text_of(_game.last_story)
	%StoryStrip.visible = not %Story.text.is_empty()
	_story_fade.restart()
	_show_choice()


## The waiting choice in a card above the bottom bar, see choice_answers.gd, while the clock
## waits. The card holds only the choice, never the passage. The strip hides while the card
## shows, so the board keeps room for hexes big enough to tap. A new choice closes the globe
## and the tree.
func _show_choice() -> void:
	_show_mutation()
	var answers := ChoiceAnswers.buttons(_game)
	var opened := not _choice_waits and not answers.is_empty()
	_choice_waits = not answers.is_empty()
	if opened and _globe_page != null:
		_close_globe()
	if opened and _tree_screen != null:
		_on_tree_closed()
		return
	%ChoiceCard.visible = _choice_waits and _tree_screen == null
	# The card takes the place of the story, the info, the moods and the bottom row.
	%StoryStrip.visible = not _choice_waits and not _story_fade.faded and not %Story.text.is_empty()
	for part: Control in [%StoryRow, %MoodBar, %BottomBar]:
		part.visible = not _choice_waits
	_board.find_hidden = _choice_waits
	_fit_info_box()
	if answers.is_empty():
		return
	var card := ChoiceAnswers.card(_game)
	%ChoiceTitle.text = card["title"]
	%ChoiceText.text = card["line"]
	%ChoiceText.visible = not card["line"].is_empty()
	%FleeButton.theme_type_variation = (
		&"SmallActionButton" if answers["first_is_action"] else &"SmallButton"
	)
	%FleeButton.text = answers["first"]
	%FleeButton.disabled = not answers["first_on"]
	%StayButton.text = answers["second"]
	%StayButton.disabled = not answers["second_on"]


## The voice says the mutation's offer or the line after the answer. The answer's line
## also follows the story on the strip; the offer does not, since the card asks it. Built
## from the story each time, so a second call does not add the line twice. On the three
## trees, the lines of the last skip or action follow too, see three_tree_story.gd.
func _show_mutation() -> void:
	var parts: Array[String] = [Narration.text_of(_game.last_story)]
	var told: Array[Dictionary] = _game.mutation.shown(_game)
	if not told.is_empty():
		_say(told)
		if not _game.mutation.waits(_game):
			parts.append(told[0]["text"])
	if not is_same(_game.three.lines.told, _three_lines):
		_three_lines = _game.three.lines.told
		_three_story = _game.story.count
	# The lines follow only the passage they came with, not the next one.
	if not _three_lines.is_empty() and _game.story.count == _three_story:
		_say(_game.three.lines.told)
		# Beside a mutation's line, one line keeps the strip short enough for a phone.
		var room: int = 1 if parts.size() > 1 else _game.three.lines.told.size()
		for beat: Dictionary in _game.three.lines.told.slice(0, room):
			parts.append(beat["text"])
	if parts.size() > 1:
		_story_fade.tell(%Story, " ".join(parts))


func _event_name(event: Dictionary) -> String:
	return _game.event_types[event["event_id"]]["name"]


func _show_selection() -> void:
	_board.show_selection(_lifted)
	_board.show_heading(_game.heading)
	_show_way_out()
	if _target < 0:
		_menu.hide()
		return
	var fight: bool = _selected >= 0 and _is_fight_target(_target)
	_head_choice.visible = not Niche.competitor_at(_game, _target) or _target == _game.heading
	_head_choice.text = STOP_HEADING_TEXT if _target == _game.heading else HEAD_TEXT
	if _game.is_open(_target) and not _game.lives_in(_target):
		_head_choice.text += "\n" + BoardMarks.HARSH_TEXT
	_fight_choice.visible = fight
	if fight:
		_fight_choice.disabled = not _game.can_spread(_selected, _target)
		_fight_choice.text = "Fight\n%s" % _fight_detail()
	_show_warning_on_fight()
	_menu.show()
	_place_menu()


## The selected region's TurnHint.region_hint(): the trait that opens a closed home, or
## the one that keeps the most alive in trouble. Without the first, a new player taps
## closed lands and thinks the taps fail.
func _show_way_out() -> void:
	var found := TurnHint.region_hint(_game, _selected)
	_way_out_trait = found.get("trait", "")
	%WayOutHint.visible = not found.is_empty()
	%WayOutHint.text = found.get("text", "")


func _place_menu() -> void:
	if not _menu.visible:
		return
	var offset := _board.global_position - global_position
	var field: Rect2 = _board.hex_rect(_target)
	field.position += offset
	var clear: Rect2 = _board.clear_area
	clear.position += offset
	var areas: Array[Rect2] = [clear, Rect2(Vector2.ZERO, size)]
	_menu.open_at(field, areas)


## What a fight for the rival's _target does, or why it cannot. A fight is a spread, so
## the same things stop it.
func _fight_detail() -> String:
	var blocker := _spread_blocker()
	if not blocker.is_empty():
		return blocker
	var going := GameState.grouped(_spreading())
	var outcome := "you win" if FightRule.species_wins(_game, _target) else "all %s die" % going
	return "%s attack · %s\n%s" % [going, outcome, FightRule.species_attack_text(_game, _target)]


## Why a spread from _selected to _target cannot happen, or "" when it can.
func _spread_blocker() -> String:
	if not _game.region_map.regions[_selected]["neighbors"].has(_target):
		return "reaches only next door"
	if not _game.is_open(_target):
		return _closed_detail()
	if _game.populations.get(_selected, 0) < GameState.SPREAD_MIN_POPULATION:
		return "needs %s here" % GameState.grouped(GameState.SPREAD_MIN_POPULATION)
	return ""


## How many a spread from _selected sends, counted as GameState.spread() counts; the tests
## check it against the result.
func _spreading() -> int:
	return GameState.PopulationScale.round_down(_game.populations.get(_selected, 0) / 2.0)


## Whether a fight for _target is one the species would lose, all attackers dying.
## A tie is a loss, as FightRule decides.
func _losing_attack() -> bool:
	return (
		Niche.competitor_at(_game, _target)
		and _game.can_spread(_selected, _target)
		and not FightRule.species_wins(_game, _target)
	)


func _show_warning_on_fight() -> void:
	var warn := _losing_attack()
	for state: StringName in WARNING_STATES:
		if warn:
			_fight_choice.add_theme_stylebox_override(state, WARNING_STYLE)
		else:
			_fight_choice.remove_theme_stylebox_override(state)


## Why the species may not enter _target: the first step of the trees that gets it there.
## Info names them all; the menu has room for one.
func _closed_detail() -> String:
	var openers: Array[String] = _game.openers_of(_target)
	return "needs %s" % openers[0] if not openers.is_empty() else CLOSED_NO_WAY


## A rival's hex next to the selected one, which a Fight spreads into.
func _is_fight_target(region_id: int) -> bool:
	var neighbors: Array = _game.region_map.regions[_selected]["neighbors"]
	return neighbors.has(region_id) and Niche.competitor_at(_game, region_id)


## A hex the species could head for: none of it lives there and no rival competes for it.
func _is_free(region_id: int) -> bool:
	return (
		_game.is_open(region_id)
		and not _game.populations.has(region_id)
		and not Niche.competitor_at(_game, region_id)
	)
