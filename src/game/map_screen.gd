## The main screen of chapter 1: the region map, where the player spreads or moves the
## species from hex to hex and ends turns. Tap a populated hex to select it, then a
## neighbor to choose Spread or Move there. Tapping any hex tells why it is good or bad
## for the species.
extends Control

const GameState := preload("res://src/game/game_state.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
## Above the 48 px a finger needs.
const BANNER_HEIGHT := 64
const BANNER_FONT_SIZE := 26
const NEWS_FADE_SECONDS := 0.5
# Loaded on press, not preloaded: the debug screen loads this scene too, and two preloads
# would form a cycle.
const DEBUG_SCREEN_PATH := "res://src/main.tscn"
const TREE_SCREEN_PATH := "res://src/game/tree_screen.tscn"
## The first game plays the seed's own planet, softened, while the player learns.
const FIRST_GAME_MILD := true

var _game: RefCounted
var _selected := -1
## The neighbor of _selected the action buttons act on, or -1 when they are hidden.
var _target := -1
var _biome_names: Dictionary = {}

@onready var _board: Control = %Board
@onready var _info: Label = %Info
@onready var _spread_button: Button = %SpreadButton
@onready var _move_button: Button = %MoveButton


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
	_spread_button.text = "Spread (%d)" % GameState.SPREAD_COST
	_move_button.text = "Move (%d)" % GameState.MOVE_COST
	_spread_button.pressed.connect(_on_action_pressed.bind(_game.spread))
	_move_button.pressed.connect(_on_action_pressed.bind(_game.move))
	%EvolveButton.pressed.connect(_on_evolve_pressed)
	_info.text = "Tap a hex with a population to spread or move from it."
	_show_game(false)


func _on_end_turn_pressed() -> void:
	_game.end_turn()
	_selected = -1
	_target = -1
	_show_game(true)
	_show_news()


func _on_region_tapped(region_id: int) -> void:
	_target = -1
	if _selected >= 0 and _is_neighbor_of_selected(region_id):
		_target = region_id
	elif _game.populations.has(region_id) and region_id != _selected:
		_selected = region_id
	else:
		_selected = -1
	_show_selection()
	_info.text = _region_info(region_id)


## action is the game's spread or move.
func _on_action_pressed(action: Callable) -> void:
	if action.call(_selected, _target):
		_selected = -1
		_target = -1
		_show_game(true)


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
	_show_events()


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
		_add_banner("%s: %s left" % [_event_name(event), _turns(left)], event)
		struck.append_array(event["regions"])
	for event: Dictionary in _game.upcoming(GameState.ANNOUNCE_TURNS):
		var wait: int = event["start_turn"] - _game.turn
		_add_banner("%s in %s" % [_event_name(event), _turns(wait)], event)
		warned.append_array(event["regions"])
	_board.show_events(warned, struck)


func _add_banner(text: String, event: Dictionary) -> void:
	var banner := Button.new()
	banner.text = text
	banner.custom_minimum_size = Vector2(0, BANNER_HEIGHT)
	banner.add_theme_font_size_override("font_size", BANNER_FONT_SIZE)
	banner.pressed.connect(func() -> void: _info.text = _event_info(event))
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


## The banner's detail: what the event is, what it changes and why it can happen here.
func _event_info(event: Dictionary) -> String:
	var type: Dictionary = _game.event_types[event["event_id"]]
	var lines: Array[String] = [
		type["name"],
		type["description"],
		"%s for %s" % [_changes_text(type["modifiers"]), _turns(int(type["duration"]))],
	]
	var cause := _cause_text(type["requires"])
	if not cause.is_empty():
		lines.append(cause)
	return "\n".join(lines)


## Such as "radiation +2, light -1".
static func _changes_text(modifiers: Dictionary) -> String:
	var parts: Array[String] = []
	for dial: String in modifiers:
		parts.append("%s %+d" % [dial, int(modifiers[dial])])
	return ", ".join(parts)


## Such as "because radiation is 3", from the planet dials the requires names. Empty when
## the event can strike on any planet.
func _cause_text(requires: Dictionary) -> String:
	var planet_dials: Dictionary = _game.planet.to_dict()
	var parts: Array[String] = []
	for dial: String in _cause_dials(requires, planet_dials):
		parts.append("%s is %s" % [dial, _dial_text(planet_dials[dial])])
	if parts.is_empty():
		return ""
	return "because %s" % " and ".join(parts)


## The dials requires names, with only the first met option of an any_of.
static func _cause_dials(requires: Dictionary, planet_dials: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for key: String in requires:
		if key != Conditions.ANY_OF:
			found.append(key)
			continue
		for option: Dictionary in requires[key]:
			if Conditions.meets(planet_dials, option):
				found.append_array(_cause_dials(option, planet_dials))
				break
	return found


static func _events_hitting(candidates: Array, region_id: int) -> Array:
	return candidates.filter(
		func(event: Dictionary) -> bool: return event["regions"].has(region_id)
	)


func _event_names(chosen: Array) -> String:
	var names: Array[String] = []
	for event: Dictionary in chosen:
		names.append(_event_name(event))
	return " and ".join(names)


func _event_name(event: Dictionary) -> String:
	return _game.event_types[event["event_id"]]["name"]


static func _turns(count: int) -> String:
	return "%d %s" % [count, "turn" if count == 1 else "turns"]


static func _dial_text(value: Variant) -> String:
	if value is Array:
		return "/".join(value)
	return str(value)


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
			if _game.can_spread(_selected, neighbor) or _game.can_move(_selected, neighbor):
				lit.append(neighbor)
	_board.show_selection(_selected, lit)
	%ActionBar.visible = _target >= 0
	if _target >= 0:
		_spread_button.disabled = not _game.can_spread(_selected, _target)
		_move_button.disabled = not _game.can_move(_selected, _target)


func _is_neighbor_of_selected(region_id: int) -> bool:
	return _game.region_map.regions[_selected]["neighbors"].has(region_id)


func _region_info(region_id: int) -> String:
	var region: Dictionary = _game.region_map.regions[region_id]
	var base_dials: Dictionary = region["dials"]
	var dials: Dictionary = _game.dials(region_id)
	var dial_texts: Array[String] = []
	for dial: String in dials:
		var text := "%s %s" % [dial, _dial_text(dials[dial])]
		if dials[dial] != base_dials[dial]:
			text += " (%+d)" % (int(dials[dial]) - int(base_dials[dial]))
		dial_texts.append(text)
	var fit_text := "fit %d%%" % _game.fit(region_id)
	var striking := _events_hitting(_game.active_at(_game.turn), region_id)
	if not striking.is_empty():
		fit_text += (" (%d%% without %s)" % [_game.fit_with(region_id, []), _event_names(striking)])
	var lines: Array[String] = [
		"%s — %s" % [_biome_names.get(region["biome"], region["biome"]), fit_text],
		", ".join(dial_texts),
	]
	for event: Dictionary in _events_hitting(_game.upcoming(GameState.ANNOUNCE_TURNS), region_id):
		var during: int = _game.fit_with(region_id, _game.active_at(event["start_turn"]))
		var modifiers: Dictionary = _game.event_types[event["event_id"]]["modifiers"]
		(
			lines
			. append(
				(
					"%s in %s: %s, fit %d%%"
					% [
						_event_name(event),
						_turns(event["start_turn"] - _game.turn),
						_changes_text(modifiers),
						during,
					]
				)
			)
		)
	var evolvable: Array[String] = _game.traits_evolvable_in(region["biome"])
	if not evolvable.is_empty():
		lines.append("Here you can evolve: %s" % ", ".join(evolvable))
	if region_id == _selected and _board.lit.is_empty():
		lines.append(
			(
				"To spread: %d EP and a population of %d. To move: %d EP."
				% [GameState.SPREAD_COST, GameState.SPREAD_MIN_POPULATION, GameState.MOVE_COST]
			)
		)
	if region_id == _target:
		lines.append_array(_blocked_reasons())
	return "\n".join(lines)


## Why each disabled action button cannot act on _target.
func _blocked_reasons() -> Array[String]:
	var reasons: Array[String] = []
	var points: int = _game.evolution_points
	if _spread_button.disabled:
		if _game.populations.get(_selected, 0) < GameState.SPREAD_MIN_POPULATION:
			reasons.append("Spread needs a population of %d." % GameState.SPREAD_MIN_POPULATION)
		else:
			reasons.append("Spread needs %d more EP." % (GameState.SPREAD_COST - points))
	if _move_button.disabled:
		if points < GameState.MOVE_COST:
			reasons.append("Move needs %d more EP." % (GameState.MOVE_COST - points))
		else:
			reasons.append("Move: this region is full.")
	return reasons
