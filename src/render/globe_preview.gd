## Globe preview: shows the globe a seed produces, so the owner can look at many seeds.
## Drag to turn the globe; let go and it keeps its slow spin.
extends Control

const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
# Loaded on press, not preloaded: the debug screen loads this scene too, and two
# preloads would form a cycle.
const DEBUG_SCREEN_PATH := "res://src/main.tscn"

## Radians the globe turns per pixel of horizontal drag.
const TURN_PER_PIXEL := 0.01

var _seed := 0
var _start_mild := false
var _seed_given := false
## The map screen's game, handed back to the debug screen on Back.
var _kept_game: RefCounted

@onready var _seed_edit: LineEdit = %SeedEdit
@onready var _mild_toggle: CheckButton = %MildToggle
@onready var _globe: Node3D = %PlanetGlobe


## Call before the preview enters the tree; without it the preview starts on a new seed.
func start_with(world_seed: int, mild: bool) -> void:
	_seed = world_seed
	_start_mild = mild
	_seed_given = true


func keep_game(game: RefCounted) -> void:
	_kept_game = game


func _ready() -> void:
	_mild_toggle.button_pressed = _start_mild
	_seed_edit.text_submitted.connect(_on_seed_submitted)
	%ShowButton.pressed.connect(func() -> void: _on_seed_submitted(_seed_edit.text))
	%NewSeedButton.pressed.connect(_on_new_seed_pressed)
	%BackButton.pressed.connect(_on_back_pressed)
	_mild_toggle.toggled.connect(func(_on: bool) -> void: _show_globe())
	%GlobeView.gui_input.connect(_on_globe_view_input)
	if _seed_given:
		_show_globe()
	else:
		_on_new_seed_pressed()


func _on_back_pressed() -> void:
	var screen: Control = (load(DEBUG_SCREEN_PATH) as PackedScene).instantiate()
	screen.start_with(_seed, _mild_toggle.button_pressed)
	screen.keep_game(_kept_game)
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
	var planet := PlanetGenerator.generate(_seed, _mild_toggle.button_pressed)
	_globe.show_planet(planet.to_dict(), _seed)
