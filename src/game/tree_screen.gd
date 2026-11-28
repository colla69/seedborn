## The skill tree of one game: every trait of this world's tree, tier 1 at the top, with
## lines from parents to children. Tap a trait to read why it fits the planet and what it
## costs, and unlock it from there. Back returns to the map of the same game.
extends Control

const GameState := preload("res://src/game/game_state.gd")
const Story := preload("res://src/evolution/story.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

## Nodes per row. Three of NODE_SIZE with GAP between fill the 672 px inside the margins.
const COLUMNS := 3
const NODE_SIZE := Vector2(208, 120)
const GAP := 24
## Extra space between tiers, so the lines from one tier to the next can be seen.
const TIER_GAP := 72
const NODE_FONT_SIZE := 22
const LINE_WIDTH := 4.0
const LINE_COLOR := Color(1, 1, 1, 0.25)
const LINE_OPEN_COLOR := Color("9be38a")
const STATE_COLORS := {
	GameState.NodeState.UNLOCKED: Color("3f8f3a"),
	GameState.NodeState.CAN_UNLOCK: Color("c99a1c"),
	GameState.NodeState.LOCKED: Color("3a4250"),
	GameState.NodeState.CLOSED: Color("2a2a2a"),
	GameState.NodeState.NEEDS_REGION: Color("2f5a80"),
}
const CLOSED_MODULATE := Color(1, 1, 1, 0.4)
const SELECTED_BORDER := 4
# Not ✓ and ✗: the default font lacks them, and the web build has no system font to fall
# back on.
const MET_MARK := "√"
const UNMET_MARK := "×"

var _game: RefCounted
var _selected := ""
## Trait id → its button on the canvas.
var _buttons: Dictionary = {}

@onready var _canvas: Control = %Canvas
@onready var _details: Label = %Details
@onready var _unlock_button: Button = %UnlockButton


## Call before the screen enters the tree.
func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	%BackButton.pressed.connect(_on_back_pressed)
	_unlock_button.pressed.connect(_on_unlock_pressed)
	_canvas.draw.connect(_draw_lines)
	DragScroll.attach(%Scroll)
	_build_nodes()
	_details.text = "Tap a trait to see what it does and what it costs."
	_show_tree()


func _on_back_pressed() -> void:
	var map: Control = (load(MAP_SCREEN_PATH) as PackedScene).instantiate()
	map.start_with(_game)
	ScreenSwap.replace(self, map)


func _on_node_pressed(trait_id: String) -> void:
	_selected = trait_id
	_show_tree()


func _on_unlock_pressed() -> void:
	if _game.unlock(_selected):
		_show_tree()


func _build_nodes() -> void:
	var y := 0.0
	for tier: int in GameState.TIER_COSTS:
		var entries: Array = _game.tree.filter(
			func(entry: Dictionary) -> bool: return int(entry["tier"]) == tier
		)
		for index: int in entries.size():
			var row := floori(index / float(COLUMNS))
			var column := index % COLUMNS
			var position_in_tier := Vector2(column, row) * (NODE_SIZE + Vector2(GAP, GAP))
			_add_node(entries[index], Vector2(0, y) + position_in_tier)
		if not entries.is_empty():
			var rows := ceili(entries.size() / float(COLUMNS))
			y += rows * (NODE_SIZE.y + GAP) - GAP + TIER_GAP
	_canvas.custom_minimum_size = Vector2(0, maxf(y - TIER_GAP, 0))


func _add_node(entry: Dictionary, at: Vector2) -> void:
	var button := Button.new()
	button.name = entry["id"]
	button.position = at
	button.size = NODE_SIZE
	button.custom_minimum_size = NODE_SIZE
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.clip_text = true
	button.add_theme_font_size_override("font_size", NODE_FONT_SIZE)
	button.pressed.connect(_on_node_pressed.bind(entry["id"]))
	_canvas.add_child(button)
	_buttons[entry["id"]] = button


func _show_tree() -> void:
	%Points.text = "%d EP" % _game.evolution_points
	for entry: Dictionary in _game.tree:
		_show_node(entry)
	_show_details()
	_canvas.queue_redraw()


func _show_node(entry: Dictionary) -> void:
	var id: String = entry["id"]
	var state: GameState.NodeState = _game.node_state(id)
	var button: Button = _buttons[id]
	button.text = "%s\n%s" % [entry["name"], _state_text(id, state)]
	button.modulate = CLOSED_MODULATE if state == GameState.NodeState.CLOSED else Color.WHITE
	var style := StyleBoxFlat.new()
	style.bg_color = STATE_COLORS[state]
	style.set_corner_radius_all(12)
	if id == _selected:
		style.set_border_width_all(SELECTED_BORDER)
		style.border_color = Color.WHITE
	for style_name: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(style_name, style)


func _state_text(trait_id: String, state: GameState.NodeState) -> String:
	match state:
		GameState.NodeState.UNLOCKED:
			return "Unlocked"
		GameState.NodeState.CAN_UNLOCK:
			return "Unlock: %d EP" % _game.cost(trait_id)
		GameState.NodeState.CLOSED:
			return "Closed"
		GameState.NodeState.NEEDS_REGION:
			return "Needs region"
	return "Locked: %d EP" % _game.cost(trait_id)


func _show_details() -> void:
	_unlock_button.visible = false
	if _selected == "":
		return
	var is_selected := func(candidate: Dictionary) -> bool: return candidate["id"] == _selected
	var entry: Dictionary = _game.tree.filter(is_selected)[0]
	var cause := Story.trait_cause(entry, _game.planet, _game.chemistry["id"])
	var lines: Array[String] = [
		"%s (%s, tier %d)" % [entry["name"], entry["kind"], entry["tier"]],
		entry["description"],
		"%s%s." % [cause.left(1).to_upper(), cause.substr(1)],
	]
	if _game.unlocked.has(_selected):
		lines.append(_game.can_unlock(_selected))
	else:
		for requirement: Dictionary in _game.requirements(_selected):
			var mark := MET_MARK if requirement["met"] else UNMET_MARK
			lines.append("%s %s" % [mark, requirement["text"]])
	if _game.can_unlock(_selected) == "":
		var closing: Array[String] = _game.closes(_selected)
		if not closing.is_empty():
			lines.append("Unlocking it closes for good: %s." % ", ".join(closing))
		_unlock_button.visible = true
	_details.text = "\n".join(lines)


func _draw_lines() -> void:
	for entry: Dictionary in _game.tree:
		var child: Button = _buttons[entry["id"]]
		for parent_id: String in entry.get("after", []):
			if not _buttons.has(parent_id):
				continue
			var parent: Button = _buttons[parent_id]
			var color := LINE_OPEN_COLOR if _game.unlocked.has(parent_id) else LINE_COLOR
			_canvas.draw_line(
				parent.position + Vector2(NODE_SIZE.x / 2, NODE_SIZE.y),
				child.position + Vector2(NODE_SIZE.x / 2, 0),
				color,
				LINE_WIDTH
			)
