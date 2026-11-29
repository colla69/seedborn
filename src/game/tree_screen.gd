## The skill tree of one game: every trait of this world's tree, a branch per column from
## each tier 1 trait down, with lines from parents to children. Tap a trait to read why it
## fits the planet and what it costs, and unlock it from there. Back returns to the map of
## the same game.
extends Control

const GameState := preload("res://src/game/game_state.gd")
const Story := preload("res://src/evolution/story.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

const NODE_SIZE := Vector2(208, 120)
## Between columns: room for up to 4 lanes of lines that run down beside a column, and
## for the line of an exclusive pair beside the column to its left.
const COLUMN_GAP := 72
const ROW_GAP := 24
## Extra space between tiers, so the lines from one tier to the next can be seen.
const TIER_GAP := 72
const NODE_FONT_SIZE := 22
const NODE_PADDING := 12
const OPEN_LINE := {"color": Color("9be38a"), "width": 5.0}
const SHUT_LINE := {"color": Color(1, 1, 1, 0.18), "width": 2.0}
## How far left of a column the line in lane 0 runs down, and how far apart the lanes are,
## so that the lines from several parents in one column stay apart.
const LANE_START := 12.0
const LANE_GAP := 12.0
const EXCLUSIVE_COLOR := Color("ff9f43")
const EXCLUSIVE_WIDTH := 3.0
const EXCLUSIVE_DASH := 12.0
## How far right of a column the line between two exclusive traits in it runs down.
const PAIR_SIDE_OFFSET := 8.0
const OR_RADIUS := 20.0
const OR_FONT_SIZE := 20
const OR_BACKGROUND := Color("1e2229")
## The fill of an unlocked trait, by the life chemistry of the game.
const CHEMISTRY_COLORS := {
	"carbon": Color("3f8f3a"),
	"iron": Color("9a4b3c"),
	"copper": Color("b5733a"),
	"crystal": Color("5a7fc0"),
	"silicon": Color("8a7a5a"),
	"sulfur": Color("a89a2a"),
}
const DEFAULT_CHEMISTRY_COLOR := Color("3f8f3a")
const LOCKED_LOOK := {
	"fill": Color("353c47"),
	"outline": Color(1, 1, 1, 0.15),
	"outline_width": 2,
	"text": Color(1, 1, 1, 0.45),
}
## The look of a node in each state. A null fill is the chemistry color. A trait that
## waits for a region looks like any other locked one.
const LOOKS := {
	GameState.NodeState.UNLOCKED:
	{"fill": null, "outline": Color.TRANSPARENT, "outline_width": 0, "text": Color.WHITE},
	GameState.NodeState.CAN_UNLOCK:
	{
		"fill": Color("2c3440"),
		"outline": Color("ffd34d"),
		"outline_width": 4,
		"text": Color("dcdcdc"),
	},
	GameState.NodeState.LOCKED: LOCKED_LOOK,
	GameState.NodeState.NEEDS_REGION: LOCKED_LOOK,
	GameState.NodeState.CLOSED:
	{
		"fill": Color("2a2a2a"),
		"outline": Color.TRANSPARENT,
		"outline_width": 0,
		"text": Color("7a7a7a"),
	},
}
const SELECTED_BORDER := 6
const STRIKE_WIDTH := 3.0
# Not ✓ and ✗: the default font lacks them, and the web build has no system font to fall
# back on.
const MET_MARK := "√"
const UNMET_MARK := "×"

var _game: RefCounted
var _selected := ""
## Trait id → its button on the canvas.
var _buttons: Dictionary = {}
## Trait id → its tree entry.
var _entries: Dictionary = {}
## Parent id → its lane beside its column, from TreeLayout.side_lanes.
var _lanes: Dictionary = {}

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
	var pairs := Control.new()
	pairs.name = "Pairs"
	pairs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pairs.set_anchors_preset(Control.PRESET_FULL_RECT)
	pairs.draw.connect(_draw_exclusive_pairs.bind(pairs))
	# An internal child at the back is drawn after, so above, every button.
	_canvas.add_child(pairs, false, Node.INTERNAL_MODE_BACK)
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
	var cells := TreeLayout.arrange(_game.tree)
	_lanes = TreeLayout.side_lanes(_game.tree, cells)
	var far_corner := Vector2.ZERO
	for entry: Dictionary in _game.tree:
		_entries[entry["id"]] = entry
		var at := _node_position(cells[entry["id"]], int(entry["tier"]))
		_add_node(entry, at)
		far_corner = far_corner.max(at + NODE_SIZE)
	_canvas.custom_minimum_size = far_corner


## A gap is left of every column, column 0 too, for the lines that run down beside it.
func _node_position(cell: Vector2i, tier: int) -> Vector2:
	var x := COLUMN_GAP + cell.x * (NODE_SIZE.x + COLUMN_GAP)
	var y := cell.y * (NODE_SIZE.y + ROW_GAP) + (tier - 1) * TIER_GAP
	return Vector2(x, y)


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
	var strike := Control.new()
	strike.name = "Strike"
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strike.set_anchors_preset(Control.PRESET_FULL_RECT)
	strike.draw.connect(_draw_strike.bind(strike, button, entry["name"]))
	button.add_child(strike)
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
	var look: Dictionary = LOOKS[state]
	var button: Button = _buttons[id]
	button.text = "%s\n%s" % [entry["name"], _state_text(id, state)]
	button.get_node("Strike").visible = state == GameState.NodeState.CLOSED
	var style := StyleBoxFlat.new()
	style.bg_color = look["fill"] if look["fill"] != null else _chemistry_color()
	style.set_corner_radius_all(12)
	style.set_content_margin_all(NODE_PADDING)
	style.set_border_width_all(look["outline_width"])
	style.border_color = look["outline"]
	if id == _selected:
		style.set_border_width_all(SELECTED_BORDER)
		style.border_color = Color.WHITE
	for style_name: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(style_name, style)
	for color_name: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		button.add_theme_color_override(color_name, look["text"])


func _chemistry_color() -> Color:
	return CHEMISTRY_COLORS.get(_game.chemistry["id"], DEFAULT_CHEMISTRY_COLOR)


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
	var entry: Dictionary = _entries[_selected]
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


## Lines to parents, the faint ones first so the open paths lie on top.
func _draw_lines() -> void:
	for is_open: bool in [false, true]:
		for entry: Dictionary in _game.tree:
			for parent_id: String in entry.get("after", []):
				if _buttons.has(parent_id) and _game.unlocked.has(parent_id) == is_open:
					_draw_parent_line(parent_id, entry["id"], OPEN_LINE if is_open else SHUT_LINE)


## Drawn on a layer above the buttons, so that no trait hides an "or".
func _draw_exclusive_pairs(layer: Control) -> void:
	for entry: Dictionary in _game.tree:
		for other_id: String in entry.get("excludes", []):
			# Each pair once, though both traits list it.
			if _buttons.has(other_id) and String(entry["id"]) < other_id:
				_draw_exclusive_pair(layer, entry["id"], other_id)


## A child in its parent's column gets a line down the column's left side, so the line
## does not run through the traits between them. Any other child gets a straight line.
func _draw_parent_line(parent_id: String, child_id: String, line: Dictionary) -> void:
	var parent := (_buttons[parent_id] as Button).get_rect()
	var child := (_buttons[child_id] as Button).get_rect()
	if is_equal_approx(parent.position.x, child.position.x):
		var side_x: float = parent.position.x - LANE_START - LANE_GAP * int(_lanes[parent_id])
		var points := PackedVector2Array(
			[
				Vector2(parent.position.x, parent.get_center().y),
				Vector2(side_x, parent.get_center().y),
				Vector2(side_x, child.get_center().y),
				Vector2(child.position.x, child.get_center().y),
			]
		)
		_canvas.draw_polyline(points, line["color"], line["width"])
		return
	var from := Vector2(parent.get_center().x, parent.end.y)
	var to := Vector2(child.get_center().x, child.position.y)
	_canvas.draw_line(from, to, line["color"], line["width"])


## Two traits in one column get a line down their right side, so that it does not run
## over the traits between them. Two in different columns get a line between the sides
## that face each other.
func _draw_exclusive_pair(layer: Control, first_id: String, second_id: String) -> void:
	var first := (_buttons[first_id] as Button).get_rect()
	var second := (_buttons[second_id] as Button).get_rect()
	if second.position.x < first.position.x:
		var swap := first
		first = second
		second = swap
	var points: Array[Vector2] = [
		Vector2(first.end.x, first.get_center().y),
		Vector2(second.position.x, second.get_center().y)
	]
	if is_equal_approx(first.position.x, second.position.x):
		var side_x := first.end.x + PAIR_SIDE_OFFSET
		points = [
			Vector2(first.end.x, first.get_center().y),
			Vector2(side_x, first.get_center().y),
			Vector2(side_x, second.get_center().y),
			Vector2(second.end.x, second.get_center().y),
		]
	for index: int in points.size() - 1:
		layer.draw_dashed_line(
			points[index], points[index + 1], EXCLUSIVE_COLOR, EXCLUSIVE_WIDTH, EXCLUSIVE_DASH
		)
	var middle := (points[0] + points[-1]) / 2
	middle.x = (points[1].x + points[-2].x) / 2
	layer.draw_circle(middle, OR_RADIUS, OR_BACKGROUND)
	layer.draw_circle(middle, OR_RADIUS, EXCLUSIVE_COLOR, false, EXCLUSIVE_WIDTH)
	var font := layer.get_theme_default_font()
	var baseline := middle + Vector2(-OR_RADIUS, font.get_ascent(OR_FONT_SIZE) / 2 - 2)
	layer.draw_string(
		font,
		baseline,
		"or",
		HORIZONTAL_ALIGNMENT_CENTER,
		OR_RADIUS * 2,
		OR_FONT_SIZE,
		EXCLUSIVE_COLOR
	)


## A line through each line of the name, which the button shows above its state line.
func _draw_strike(strike: Control, button: Button, trait_name: String) -> void:
	var font := button.get_theme_font("font")
	var width := NODE_SIZE.x - 2 * NODE_PADDING
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var name_size := font.get_multiline_string_size(
		trait_name, HORIZONTAL_ALIGNMENT_CENTER, width, NODE_FONT_SIZE, -1, flags
	)
	var line_height := font.get_height(NODE_FONT_SIZE)
	var name_lines := maxi(roundi(name_size.y / line_height), 1)
	var top := (NODE_SIZE.y - (name_lines + 1) * line_height) / 2
	var left := (NODE_SIZE.x - name_size.x) / 2
	for line: int in name_lines:
		var y := top + (line + 0.5) * line_height
		strike.draw_line(
			Vector2(left, y),
			Vector2(left + name_size.x, y),
			LOOKS[GameState.NodeState.CLOSED]["text"],
			STRIKE_WIDTH
		)
