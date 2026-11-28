## The main screen of chapter 1: the region map, where the player spreads the species
## from hex to hex and ends turns. Tap a populated hex to select it, then a lit neighbor
## to spread there. Tapping any hex tells why it is good or bad for the species.
extends Control

const GameState := preload("res://src/game/game_state.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
# Loaded on press, not preloaded: the debug screen loads this scene too, and two preloads
# would form a cycle.
const DEBUG_SCREEN_PATH := "res://src/main.tscn"
const TREE_SCREEN_PATH := "res://src/game/tree_screen.tscn"
## The first game plays the seed's own planet, softened, while the player learns.
const FIRST_GAME_MILD := true

var _game: RefCounted
var _selected := -1
var _biome_names: Dictionary = {}

@onready var _board: Control = %Board
@onready var _info: Label = %Info


## Call before the screen enters the tree; without it the screen starts a new game.
func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	if _game == null:
		# Picking a seed is not generation, so the global RNG is fine here: the world
		# itself still comes only from the seed.
		_game = GameState.new_game(randi(), FIRST_GAME_MILD)
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		_biome_names[biome["id"]] = biome["name"]
	_board.setup(_game.region_map)
	_board.region_tapped.connect(_on_region_tapped)
	%EndTurnButton.pressed.connect(_on_end_turn_pressed)
	%DebugButton.pressed.connect(_on_debug_pressed)
	%EvolveButton.pressed.connect(_on_evolve_pressed)
	_info.text = "Tap a hex with a population to spread from it."
	_show_game(false)


func _on_end_turn_pressed() -> void:
	_game.end_turn()
	_selected = -1
	_show_game(true)


func _on_region_tapped(region_id: int) -> void:
	if _selected >= 0 and _game.spread(_selected, region_id):
		_selected = -1
		_show_game(true)
	elif _game.populations.has(region_id) and region_id != _selected:
		_selected = region_id
		_show_selection()
	else:
		_selected = -1
		_show_selection()
	_info.text = _region_info(region_id)


func _on_debug_pressed() -> void:
	var screen: Control = (load(DEBUG_SCREEN_PATH) as PackedScene).instantiate()
	screen.start_with(_game.world_seed, _game.mild)
	screen.keep_game(_game)
	ScreenSwap.replace(self, screen)


func _on_evolve_pressed() -> void:
	var screen: Control = (load(TREE_SCREEN_PATH) as PackedScene).instantiate()
	screen.start_with(_game)
	ScreenSwap.replace(self, screen)


func _show_game(animate: bool) -> void:
	%Turn.text = "Turn %d" % _game.turn
	%Points.text = "%d EP" % _game.evolution_points
	%Seed.text = "Seed %d" % _game.world_seed
	%LastPoints.text = _last_points_text()
	_board.show_populations(_game.populations, animate)
	_show_selection()


func _last_points_text() -> String:
	# Before the first turn there is nothing to explain, and "base 0 (2 + 0 regions)" would not add up.
	if _game.turn == 1:
		return "Last turn: none yet"
	var regions: int = _game.last_regions_held
	return (
		"Last turn: +%d base (%d + %d %s), +%d pressure"
		% [
			_game.last_base_points,
			GameState.BASE_POINTS,
			regions,
			"region" if regions == 1 else "regions",
			_game.last_pressure_points,
		]
	)


func _show_selection() -> void:
	var lit: Array[int] = []
	if _selected >= 0:
		for neighbor: int in _game.region_map.regions[_selected]["neighbors"]:
			if _game.can_spread(_selected, neighbor):
				lit.append(neighbor)
	_board.show_selection(_selected, lit)


func _region_info(region_id: int) -> String:
	var region: Dictionary = _game.region_map.regions[region_id]
	var dials: Dictionary = region["dials"]
	var dial_texts: Array[String] = []
	for dial: String in dials:
		var value: Variant = dials[dial]
		if value is Array:
			value = "/".join(value)
		dial_texts.append("%s %s" % [dial, value])
	var lines: Array[String] = [
		(
			"%s — fit %d%%"
			% [_biome_names.get(region["biome"], region["biome"]), _game.fit(region_id)]
		),
		", ".join(dial_texts),
	]
	if region_id == _selected and _board.lit.is_empty():
		lines.append(
			(
				"To spread: %d EP and a population of %d."
				% [GameState.SPREAD_COST, GameState.SPREAD_MIN_POPULATION]
			)
		)
	return "\n".join(lines)
