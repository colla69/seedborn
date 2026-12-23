## Globe preview: shows the globe a seed produces, so the owner can look at many seeds.
## Drag to turn the globe; let go and it keeps its slow spin. Opened from the map with
## show_game, it shows only the planet of that game, with no seed controls. Under the
## globe the page scrolls down through the planet's conditions, its ambient and its biomes.
## Behind it all lies the seed's starfield, which moves with the globe's turn and the scroll.
extends Control

## Back pressed on a globe opened over the map with show_game: the map frees the page.
signal closed

const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const Planet := preload("res://src/world/planet.gd")
const PlanetDescription := preload("res://src/world/planet_description.gd")
const Story := preload("res://src/evolution/story.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
# Loaded on press, not preloaded: the debug screen loads this scene too, and two
# preloads would form a cycle.
const DEBUG_SCREEN_PATH := "res://src/main.tscn"
const GAME_TITLE := "Your planet"

## Radians the globe turns per pixel of horizontal drag.
const TURN_PER_PIXEL := 0.01
const CONDITION_ICON_SIZE := Vector2(48, 48)
const SWATCH_SIZE := Vector2(40, 40)
## The globe's part of the screen height, which leaves the conditions room below it.
const GLOBE_HEIGHT_SHARE := 0.45
## The biome lines sit a little behind the biome names.
const LINE_TINT := Color(1, 1, 1, 0.75)

var _seed := 0
var _start_mild := false
var _seed_given := false
## The map screen's game, handed back to the debug screen on Back.
var _kept_game: RefCounted
var _kept_report: Dictionary = {}
## The game whose planet the preview shows; the page then lies over the map screen.
var _played_game: RefCounted

@onready var _seed_edit: LineEdit = %SeedEdit
@onready var _mild_toggle: CheckButton = %MildToggle
@onready var _globe: Node3D = %PlanetGlobe
@onready var _stars: Control = %Starfield


## Call before the preview enters the tree; without it the preview starts on a new seed.
func start_with(world_seed: int, mild: bool) -> void:
	_seed = world_seed
	_start_mild = mild
	_seed_given = true


func keep_game(game: RefCounted) -> void:
	_kept_game = game


## The Debug screen's report, handed back to it on Back.
func keep_report(report: Dictionary) -> void:
	_kept_report = report


## Call before the preview enters the tree: shows the planet of this game, the player's own.
## The page then lies over the map screen, and Back emits closed instead of changing screens.
func show_game(game: RefCounted) -> void:
	start_with(game.world_seed, game.mild)
	_played_game = game


func _ready() -> void:
	_add_background()
	_mild_toggle.button_pressed = _start_mild
	_seed_edit.text_submitted.connect(_on_seed_submitted)
	%ShowButton.pressed.connect(func() -> void: _on_seed_submitted(_seed_edit.text))
	%NewSeedButton.pressed.connect(_on_new_seed_pressed)
	%BackButton.pressed.connect(_on_back_pressed)
	_mild_toggle.toggled.connect(func(_on: bool) -> void: _show_globe())
	get_viewport().size_changed.connect(_fit_globe_height)
	_fit_globe_height()
	%GlobeView.gui_input.connect(_on_globe_view_input)
	# A turn of TURN_PER_PIXEL radians moves the globe's surface about one pixel.
	_globe.turned.connect(func(radians: float) -> void: _stars.turn(radians / TURN_PER_PIXEL))
	(%Scroll as ScrollContainer).get_v_scroll_bar().value_changed.connect(_stars.scroll_to)
	_put_sections_on_glass()
	if _played_game != null:
		%Title.text = GAME_TITLE
		for control: Control in [%SeedRow, %NewSeedButton, _mild_toggle]:
			control.hide()
	if _seed_given:
		_show_globe()
	else:
		_on_new_seed_pressed()


## Opaque, as a screen of its own: the map it lies over must not show through.
func _add_background() -> void:
	var background := ColorRect.new()
	background.color = RenderingServer.get_default_clear_color()
	background.color.a = 1.0
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# An internal child at the front is drawn first, so behind every other child.
	add_child(background, false, Node.INTERNAL_MODE_FRONT)


## The text under the globe stays readable over the stars.
func _put_sections_on_glass() -> void:
	for panel: PanelContainer in [%ConditionsPanel, %AmbientPanel, %BiomesPanel]:
		var glass := FullScreenSheet.glass()
		glass.set_content_margin_all(FullScreenSheet.GAP)
		panel.add_theme_stylebox_override("panel", glass)


func _fit_globe_height() -> void:
	%GlobeView.custom_minimum_size.y = get_viewport_rect().size.y * GLOBE_HEIGHT_SHARE


func _on_back_pressed() -> void:
	if _played_game != null:
		closed.emit()
		return
	var screen: Control = (load(DEBUG_SCREEN_PATH) as PackedScene).instantiate()
	screen.start_with(_seed, _mild_toggle.button_pressed)
	screen.keep_game(_kept_game)
	screen.keep_report(_kept_report)
	ScreenSwap.replace(self, screen)


func _on_seed_submitted(text: String) -> void:
	var trimmed := text.strip_edges()
	if trimmed.is_valid_int():
		_seed = trimmed.to_int()
	_show_globe()


func _on_new_seed_pressed() -> void:
	# Picking a seed is not generation, so the global RNG is fine here: the planet itself
	# still comes only from the seed.
	var previous := _seed
	while _seed == previous:
		_seed = randi()
	_show_globe()


func _on_globe_view_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_globe.turn((event as InputEventScreenDrag).relative.x * TURN_PER_PIXEL)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# Godot also sends a touch drag as a mouse motion; turning on both would double it.
		var from_touch := motion.device == InputEvent.DEVICE_ID_EMULATION
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT and not from_touch:
			_globe.turn(motion.relative.x * TURN_PER_PIXEL)


func _show_globe() -> void:
	_seed_edit.text = str(_seed)
	var planet: Planet
	var region_map: RefCounted
	var lived_ids: Array = []
	if _played_game != null:
		planet = _played_game.planet
		region_map = _played_game.region_map
		lived_ids = _played_game.populations.keys()
	else:
		planet = PlanetGenerator.generate(_seed, _mild_toggle.button_pressed)
		region_map = RegionMap.generate(_seed, planet)
	_globe.show_planet(planet, _seed, region_map, lived_ids)
	_stars.lay_out(_seed)
	_show_conditions(planet)
	%Ambient.text = PlanetDescription.ambient(_seed, planet)
	_show_biomes(
		PlanetDescription.biome_rows(_seed, region_map), PlanetPalettes.base_colors(planet)
	)


## One cell per level dial: its tinted icon above its word, such as "heavy".
func _show_conditions(planet: Planet) -> void:
	_clear(%Conditions)
	for dial: String in Planet.LEVEL_DIALS:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon := TextureRect.new()
		icon.name = "%sIcon" % dial.capitalize()
		icon.texture = load(ConditionIcons.icon_path(dial))
		icon.modulate = ConditionIcons.color(dial)
		icon.custom_minimum_size = CONDITION_ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = ConditionIcons.name_of(dial)
		cell.add_child(icon)
		var word := Label.new()
		word.text = Story.LEVEL_WORDS[dial][planet.get(dial)]
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(word)
		%Conditions.add_child(cell)


## One row per biome: its map color from biome_colors, "Name · 32%", and its line under them.
func _show_biomes(rows: Array[Dictionary], biome_colors: Dictionary) -> void:
	_clear(%Biomes)
	for row: Dictionary in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var swatch := ColorRect.new()
		swatch.color = biome_colors.get(row["id"], HexBoard.UNKNOWN_BIOME_COLOR)
		swatch.custom_minimum_size = SWATCH_SIZE
		swatch.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(swatch)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(_wrapping_label("%s · %d%%" % [row["name"], row["share"]]))
		var said := _wrapping_label(row["line"])
		said.modulate = LINE_TINT
		text.add_child(said)
		line.add_child(text)
		%Biomes.add_child(line)


static func _wrapping_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 1
	return label


static func _clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()
