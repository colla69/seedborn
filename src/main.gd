## Debug screen: shows the planet a seed produces, the chemistries and traits it allows,
## so the owner can check seeds by eye.
extends Control

const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const Planet := preload("res://src/world/planet.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
# Loaded on press, not preloaded: the preview loads this scene too, and two preloads
# would form a cycle.
const GLOBE_PREVIEW_PATH := "res://src/render/globe_preview.tscn"
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"
const GameState := preload("res://src/game/game_state.gd")

const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const BAR_COLORS := ConditionIcons.DIAL_COLORS
const LIQUID_COLORS := ConditionIcons.LIQUID_COLORS
## The game must credit the icons' authors, under CC BY 3.0.
const CREDITS_PATH := "res://assets/icons/CREDITS.md"
const ROW_HEIGHT := 41
const VOICE_AUTOLOAD := "Voice"
const ClockSettings := preload("res://src/game/clock_settings.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const GameReport := preload("res://src/game/game_report.gd")
const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const COPIED_TEXT := "Copied"
const THREE_TREES_TEXT := "Three trees (next new game)"
## The evolution points one press of the test button adds.
const TEST_POINTS := 500

## The file the pace of the game clock is saved in. Set it before the screen enters the tree.
var clock_settings_path := ClockSettings.DEFAULT_PATH
## Opens the report's link in a new page. Tests set their own, so they never open a
## browser. Never a navigation of the game's own page: the game has no save file and would
## be lost.
var open_url: Callable = OS.shell_open
var _seed := 0
var _start_mild := false
var _seed_given := false
## The game the map screen was showing, given back on Back.
var _kept_game: RefCounted
## The report the map took as Debug was pressed, from GameReport.take(), or empty.
var _report: Dictionary = {}
## What the kept game can take now on the three trees, one button each.
var _three_list := VBoxContainer.new()

@onready var _seed_edit: LineEdit = %SeedEdit
@onready var _mild_toggle: CheckButton = %MildToggle
@onready var _dials: VBoxContainer = %Dials


## Call before the screen enters the tree; without it the screen starts on a new seed.
func start_with(world_seed: int, mild: bool) -> void:
	_seed = world_seed
	_start_mild = mild
	_seed_given = true


## Back returns to this game while the shown seed and Mild match it. Otherwise, Back starts
## a new game on the shown seed.
func keep_game(game: RefCounted) -> void:
	_kept_game = game


## Call before the screen enters the tree: the report block shows, for this report. Back to
## the map drops it.
func keep_report(report: Dictionary) -> void:
	_report = report


func _ready() -> void:
	%ReportBlock.visible = not _report.is_empty()
	%ReportButton.pressed.connect(func() -> void: open_url.call(GameReport.url(_report)))
	%CopyReportButton.pressed.connect(_on_copy_report_pressed)
	_mild_toggle.button_pressed = _start_mild
	DragScroll.attach(%Scroll)
	%BackButton.pressed.connect(_on_back_pressed)
	_seed_edit.text_submitted.connect(_on_seed_submitted)
	%ShowButton.pressed.connect(func() -> void: _on_seed_submitted(_seed_edit.text))
	%NewSeedButton.pressed.connect(_on_new_seed_pressed)
	%GlobeButton.pressed.connect(_on_globe_pressed)
	%CreatureStepsButton.pressed.connect(_on_creature_steps_pressed)
	%AddPointsButton.pressed.connect(_on_add_points_pressed)
	%PaceEdit.text = str(ClockSettings.pace(clock_settings_path))
	%PaceEdit.text_submitted.connect(func(_text: String) -> void: _save_pace())
	%PaceButton.pressed.connect(_save_pace)
	_add_three_trees()
	_mild_toggle.toggled.connect(func(_on: bool) -> void: _show_planet())
	%Credits.text = "Credits\n%s" % FileAccess.get_file_as_string(CREDITS_PATH)
	var voice := get_tree().root.get_node_or_null(VOICE_AUTOLOAD)
	%VoiceStatus.text = "Voice: not loaded" if voice == null else _voice_text(voice.status())
	if _seed_given:
		_show_planet()
	else:
		_on_new_seed_pressed()


## Puts the switch "Three trees" under the button that adds points, and under it the list
## of what the kept game can take now, when it runs on the three trees.
func _add_three_trees() -> void:
	var holder: Node = %AddPointsButton.get_parent()
	var toggle := CheckButton.new()
	toggle.name = "ThreeTreesToggle"
	toggle.text = THREE_TREES_TEXT
	toggle.custom_minimum_size = %MildToggle.custom_minimum_size
	toggle.button_pressed = ClockSettings.three_trees(clock_settings_path)
	toggle.toggled.connect(
		func(on: bool) -> void: ClockSettings.save_three_trees(clock_settings_path, on)
	)
	holder.add_child(toggle)
	holder.move_child(toggle, %AddPointsButton.get_index() + 1)
	_three_list.name = "ThreeTreesList"
	holder.add_child(_three_list)
	holder.move_child(_three_list, toggle.get_index() + 1)
	_fill_three_list()


## One button for each trait or answer the kept game can take now. A press takes it.
func _fill_three_list() -> void:
	for old: Node in _three_list.get_children():
		_three_list.remove_child(old)
		old.queue_free()
	if _kept_game == null or _kept_game.three == null:
		return
	for entry: Dictionary in _kept_game.three.open_now(_kept_game):
		var button := Button.new()
		var place: String = entry["biome"] if entry["biome"] != "" else "species"
		button.text = "%s (%s), %d EP" % [entry["name"], place, entry["cost"]]
		button.clip_text = true
		button.custom_minimum_size = %AddPointsButton.custom_minimum_size
		button.pressed.connect(
			func() -> void:
				_kept_game.unlock(entry["id"], entry["biome"])
				_fill_three_list()
		)
		_three_list.add_child(button)


## Opens the creature steps for the kept game, or else for a game on the three trees of
## the shown seed, so the land is its home.
func _on_creature_steps_pressed() -> void:
	var game := _kept_game
	if game == null:
		game = GameState.new_game(_seed, _mild_toggle.button_pressed, true)
	var page := CreatureSteps.new()
	page.start_with(game)
	add_child(page)


func _on_globe_pressed() -> void:
	var preview: Control = (load(GLOBE_PREVIEW_PATH) as PackedScene).instantiate()
	preview.start_with(_seed, _mild_toggle.button_pressed)
	preview.keep_game(_kept_game)
	preview.keep_report(_report)
	ScreenSwap.replace(self, preview)


func _on_copy_report_pressed() -> void:
	DisplayServer.clipboard_set(GameReport.text(_report))
	%CopyReportButton.text = COPIED_TEXT


## Saves the typed pace of the game clock when it is a number above 0. Otherwise the field
## shows the saved pace again.
func _save_pace() -> void:
	var typed: String = %PaceEdit.text.strip_edges()
	if typed.is_valid_float() and typed.to_float() > 0.0:
		ClockSettings.save_pace(clock_settings_path, typed.to_float())
	%PaceEdit.text = str(ClockSettings.pace(clock_settings_path))


func _on_back_pressed() -> void:
	# A tap on Back does not submit the field, so a typed pace is saved here.
	_save_pace()
	var map: Control = (load(MAP_SCREEN_PATH) as PackedScene).instantiate()
	map.clock_settings_path = clock_settings_path
	# A tap on Back does not submit the field, so a typed seed is read here.
	_seed = _seed_from(_seed_edit.text)
	# Only an unchanged seed and setting give back the kept game, so a look at this
	# screen does not lose a game in progress.
	if not _back_keeps_game():
		var three := ClockSettings.three_trees(clock_settings_path)
		_kept_game = GameState.new_game(_seed, _mild_toggle.button_pressed, three)
	map.start_with(_kept_game)
	ScreenSwap.replace(self, map)


func _on_seed_submitted(text: String) -> void:
	_seed = _seed_from(text)
	_show_planet()


## The seed in the text, or the current seed when the text is not a whole number.
func _seed_from(text: String) -> int:
	var trimmed := text.strip_edges()
	if trimmed.is_valid_int():
		return trimmed.to_int()
	return _seed


func _on_new_seed_pressed() -> void:
	# Picking a seed is not generation, so the global RNG is fine here: the planet itself
	# still comes only from the seed.
	_seed = randi()
	_show_planet()


func _show_planet() -> void:
	_seed_edit.text = str(_seed)
	for row in _dials.get_children():
		row.free()
	var planet := PlanetGenerator.generate(_seed, _mild_toggle.button_pressed)
	var dials := planet.to_dict()
	for dial: String in BAR_COLORS:
		_dials.add_child(_level_row(dial, dials[dial]))
	_dials.add_child(_liquid_row(planet.liquid))
	_dials.add_child(_row(Planet.GEOLOGY_DIAL, planet.geology))
	var chemistry := ChemistryPicker.chemistry(_seed, planet)
	var chemistry_id: String = chemistry["id"]
	%Chemistry.text = "chemistry: %s — %s" % [chemistry["name"], chemistry["description"]]
	%PossibleChemistries.text = (
		"possible chemistries: %s" % _names(ChemistryPicker.possible_chemistries(planet))
	)
	var possible := TraitPicker.possible_traits(planet, chemistry_id)
	var tree := SkillTree.build(_seed, planet, RegionMap.generate(_seed, planet))
	var starting := TraitPicker.starting_traits(tree)
	%PossibleTraits.text = "possible: %s" % _names(possible)
	%StartingTraits.text = "starting: %s" % _names(starting)
	_show_last_points()


## The EP breakdown of the kept game and the test-points button, only while Back would
## return to the kept game.
func _show_last_points() -> void:
	var label: Label = %LastPoints
	var button: Button = %AddPointsButton
	label.visible = _back_keeps_game()
	button.visible = label.visible
	if label.visible:
		label.text = _last_points_text(_kept_game)
		_show_points_button()


## True while the shown seed and Mild are the kept game's own, so Back returns to it.
func _back_keeps_game() -> bool:
	return (
		_kept_game != null
		and _kept_game.world_seed == _seed
		and _kept_game.mild == _mild_toggle.button_pressed
	)


## A gift for testing late traits: the points skip the points history and the clock.
func _on_add_points_pressed() -> void:
	_kept_game.evolution_points += TEST_POINTS
	_show_points_button()


func _show_points_button() -> void:
	%AddPointsButton.text = ("Add %d EP (you have %d)" % [TEST_POINTS, _kept_game.evolution_points])


## How the game in progress earned its EP in the last skip.
static func _last_points_text(game: RefCounted) -> String:
	# Before the first skip there is nothing to explain, and "base 0 (2 + 0 regions)" would not add up.
	if game.turn == 1:
		return "Last %s: none yet" % GameState.years_text(1)
	var regions: int = game.last_regions_held
	return (
		"Last %s: +%d base (%d + %d %s / %d), +%d pressure"
		% [
			GameState.years_text(1),
			game.last_base_points,
			GameState.BASE_POINTS,
			regions,
			"region" if regions == 1 else "regions",
			GameState.SkipEnd.HEXES_PER_BASE_POINT,
			game.last_pressure_points,
		]
	)


## Why the voice may be silent on this device, such as an iPhone, from VoiceSpeaker.status().
static func _voice_text(status: Dictionary) -> String:
	return (
		(
			"Voice\ntext-to-speech: %s\nvoices: %d (%d English)\nvoice picked: %s"
			+ "\nlast line: %s\nunlocked by a tap: %s"
		)
		% [
			"yes" if status["text_to_speech"] else "no",
			status["voices"],
			status["english_voices"],
			status["voice"],
			status["last_line"],
			"yes" if status["unlocked"] else "no",
		]
	)


func _names(entries: Array) -> String:
	return ", ".join(entries.map(func(entry: Dictionary) -> String: return entry["name"]))


func _level_row(dial: String, level: int) -> Control:
	var row := _row(dial, level)
	var bar := ProgressBar.new()
	bar.min_value = Planet.LEVEL_MIN
	bar.max_value = Planet.LEVEL_MAX
	bar.value = level
	bar.show_percentage = false
	bar.custom_minimum_size.y = ROW_HEIGHT
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var palette := PlanetPalette.current()
	var radius := roundi(ROW_HEIGHT / 2.0)
	bar.add_theme_stylebox_override(
		"fill", PlanetPalette.box(BAR_COLORS[dial], Color.TRANSPARENT, radius, 0)
	)
	bar.add_theme_stylebox_override(
		"background", PlanetPalette.box(palette["glass"], palette["foam"], radius, 0)
	)
	row.add_child(bar)
	return row


func _liquid_row(liquid: String) -> Control:
	var row := _row("liquid", liquid)
	var word := Label.new()
	word.text = liquid
	word.custom_minimum_size.y = ROW_HEIGHT
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.add_theme_color_override("font_color", LIQUID_COLORS[liquid])
	row.add_child(word)
	return row


## The word stays beside the icon here, so the player can learn the icons on this screen.
func _row(dial: String, value: Variant) -> Control:
	var row := VBoxContainer.new()
	var name_label := RichTextLabel.new()
	name_label.name = "Name"
	name_label.bbcode_enabled = true
	name_label.fit_content = true
	# A geology value prints as ["iron", "copper"], whose bracket would open a BBCode tag.
	var value_text := str(value).replace("[", "[lb]")
	name_label.text = "%s %s: %s" % [_row_icons(dial, value), dial, value_text]
	row.add_child(name_label)
	return row


func _row_icons(dial: String, value: Variant) -> String:
	if dial == Planet.LIQUID_DIAL or dial == Planet.GEOLOGY_DIAL:
		return ConditionIcons.value(dial, value)
	return ConditionIcons.icon(dial)
