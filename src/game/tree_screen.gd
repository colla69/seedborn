## The skill tree of one game: every trait of this world's tree, the branches packed side
## by side in shelves so the tree scrolls only up and down, with lines from parents to
## children. Tap a trait and a sheet slides up over the bottom of the tree: it tells why the
## trait fits the planet and what it costs, and unlocks it. Close, or a tap on empty tree
## space, hides the sheet. Back returns to the map of the same game.
extends Control

const GameState := preload("res://src/game/game_state.gd")
const Story := preload("res://src/evolution/story.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

## The widest a node gets. Nodes get narrower when a branch needs more columns than fit
## TREE_WIDTH at this width.
const NODE_SIZE := Vector2(208, 120)
## The width of the scroll area on a 720 px phone screen, inside the screen's margins. The
## tree never gets wider, so it scrolls only up and down.
const TREE_WIDTH := 672.0
## Right of the last column: room for the "or" of a pair in that column.
const RIGHT_MARGIN := 32.0
## Between columns: room for the lanes of lines that run down beside a column, and for the
## line of an exclusive pair beside the column to its left. A gap gets what the nodes
## leave of the width, between these two.
const MIN_COLUMN_GAP := 60.0
const MAX_COLUMN_GAP := 128.0
const ROW_GAP := 24
## Extra space above a row that a straight line arrives in, so the line can be seen, and
## above a row where a branch starts, so the shelves read apart.
const TIER_GAP := 32
## The details sheet's height. The tree has this much room below its last row, so that
## any trait can scroll up above the open sheet.
const SHEET_HEIGHT := 520.0
const SLIDE_SECONDS := 0.2
## Opaque, so the tree under the sheet does not show through.
const SHEET_COLOR := Color("252a33")
## The theme type variation of a trait node, which gives its font size.
const NODE_THEME_TYPE := &"SmallButton"
## On a node narrower than NODE_SIZE, a smaller size, so that "Locked: 12 EP" still fits
## on one line.
const NARROW_THEME_TYPE := &"NarrowButton"
const NODE_PADDING := 12
const NARROW_PADDING := 8
const OPEN_LINE := {"color": Color("9be38a"), "width": 5.0}
const SHUT_LINE := {"color": Color(1, 1, 1, 0.18), "width": 2.0}
## How far left of a column the line in lane 0 runs down, and how far apart the lanes are
## at most, so that the lines from several parents in one column stay apart. Lanes move
## closer when more of them have to fit into a gap.
const LANE_START := 8.0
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
## Trait id → its branch, from TreeLayout.branch_index.
var _branch_of: Dictionary = {}
## Where a press on empty tree space started, to tell a tap from a drag.
var _press_at := Vector2.INF
var _node_size := NODE_SIZE
## Whether the nodes are narrower than NODE_SIZE, and so take NARROW_THEME_TYPE.
var _narrow := false
var _theme_type := NODE_THEME_TYPE
var _font_size := 0
var _padding := NODE_PADDING
var _column_gap := MIN_COLUMN_GAP
var _lane_step := LANE_GAP

@onready var _canvas: Control = %Canvas
@onready var _scroll: ScrollContainer = %Scroll
@onready var _sheet: Control = %Sheet
@onready var _details: Label = %Details
@onready var _unlock_button: Button = %UnlockButton


## Call before the screen enters the tree.
func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	%BackButton.pressed.connect(_on_back_pressed)
	%CloseButton.pressed.connect(_close_sheet)
	_unlock_button.pressed.connect(_on_unlock_pressed)
	_canvas.draw.connect(_draw_lines)
	_canvas.gui_input.connect(_on_canvas_input)
	_sheet.offset_top = -SHEET_HEIGHT
	var sheet_style := StyleBoxFlat.new()
	sheet_style.bg_color = SHEET_COLOR
	sheet_style.corner_radius_top_left = 24
	sheet_style.corner_radius_top_right = 24
	_sheet.add_theme_stylebox_override("panel", sheet_style)
	var pairs := Control.new()
	pairs.name = "Pairs"
	pairs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pairs.set_anchors_preset(Control.PRESET_FULL_RECT)
	pairs.draw.connect(_draw_exclusive_pairs.bind(pairs))
	# An internal child at the back is drawn after, so above, every button.
	_canvas.add_child(pairs, false, Node.INTERNAL_MODE_BACK)
	var tree_drag: Node = DragScroll.attach(_scroll)
	# The open sheet lies over the scroll area, and a drag on it must not move the tree.
	tree_drag.covers = [_sheet] as Array[Control]
	DragScroll.attach(%DetailsScroll)
	_build_nodes()
	_show_tree()


func _on_back_pressed() -> void:
	var map: Control = (load(MAP_SCREEN_PATH) as PackedScene).instantiate()
	map.start_with(_game)
	ScreenSwap.replace(self, map)


func _on_node_pressed(trait_id: String) -> void:
	_selected = trait_id
	_show_tree()
	if not _sheet.visible:
		_open_sheet()
	_scroll_above_sheet(_buttons[trait_id])


func _open_sheet() -> void:
	_sheet.visible = true
	var shown_y := size.y - SHEET_HEIGHT
	var slide := create_tween()
	slide.tween_property(_sheet, "position:y", shown_y, SLIDE_SECONDS).from(size.y)


func _close_sheet() -> void:
	_sheet.visible = false
	_selected = ""
	_show_tree()


## Scrolls the tree so that the button lies above the open sheet, with a row gap to spare.
## The sheet's place is where it ends its slide.
func _scroll_above_sheet(button: Button) -> void:
	var sheet_top := get_global_rect().end.y - SHEET_HEIGHT
	var below := button.get_global_rect().end.y + ROW_GAP - sheet_top
	if below > 0:
		_scroll.scroll_vertical += ceili(below)


## A tap on empty tree space closes the sheet. A drag there scrolls the tree and does not.
func _on_canvas_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_press_at = press.global_position
	elif press.global_position.distance_to(_press_at) <= DragScroll.DRAG_THRESHOLD:
		_close_sheet()


func _on_unlock_pressed() -> void:
	if _game.unlock(_selected):
		_show_tree()


func _build_nodes() -> void:
	var cells := TreeLayout.arrange(_game.tree)
	_lanes = TreeLayout.side_lanes(_game.tree, cells)
	_branch_of = TreeLayout.branch_index(_game.tree)
	_fit_to_width(cells)
	var tops := _row_tops(cells)
	var far_corner := Vector2.ZERO
	for entry: Dictionary in _game.tree:
		_entries[entry["id"]] = entry
		var cell: Vector2i = cells[entry["id"]]
		# A gap is left of every column, column 0 too, for the lines that run down beside it.
		var at := Vector2(_column_gap + cell.x * (_node_size.x + _column_gap), tops[cell.y])
		_add_node(entry, at)
		far_corner = far_corner.max(at + _node_size)
	_canvas.custom_minimum_size = far_corner + Vector2(0, SHEET_HEIGHT)


## How far left of its column the line from a parent to a child in that column runs down.
func side_line_x(parent_id: String) -> float:
	var left: float = (_buttons[parent_id] as Button).position.x
	return left - LANE_START - _lane_step * int(_lanes[parent_id])


## Sets the node width and font, the column gap and the lane step so that the widest
## branch, with its lanes, fits TREE_WIDTH.
func _fit_to_width(cells: Dictionary) -> void:
	var columns := 1
	for id: String in cells:
		columns = maxi(columns, (cells[id] as Vector2i).x + 1)
	var share := floorf((TREE_WIDTH - RIGHT_MARGIN) / columns)
	_node_size = Vector2(minf(NODE_SIZE.x, share - MIN_COLUMN_GAP), NODE_SIZE.y)
	_narrow = _node_size.x < NODE_SIZE.x
	_theme_type = NARROW_THEME_TYPE if _narrow else NODE_THEME_TYPE
	_font_size = get_theme_font_size("font_size", _theme_type)
	_padding = NARROW_PADDING if _narrow else NODE_PADDING
	_column_gap = minf(MAX_COLUMN_GAP, share - _node_size.x)
	var lanes := 1
	for parent_id: String in _lanes:
		lanes = maxi(lanes, int(_lanes[parent_id]) + 1)
	# The pair line of the column to the left runs down this gap too.
	var room := _column_gap - LANE_START - PAIR_SIDE_OFFSET - EXCLUSIVE_WIDTH
	_lane_step = minf(LANE_GAP, room / maxi(lanes - 1, 1))


## Row → its top on the canvas. A row is TIER_GAP lower when a branch starts in it, or
## when a straight line arrives in it from a parent in another column. A line from a parent
## in the same column runs down beside it and needs no gap.
func _row_tops(cells: Dictionary) -> Dictionary:
	var parents := TreeLayout.parents_in_tree(_game.tree)
	var rows := 0
	var gapped := {}
	for id: String in parents:
		var cell: Vector2i = cells[id]
		rows = maxi(rows, cell.y + 1)
		var parent_ids: Array[String] = parents[id]
		if parent_ids.is_empty():
			gapped[cell.y] = true
		for parent_id: String in parent_ids:
			if _lanes_line(parent_id, id, cells):
				continue
			gapped[cell.y] = true
	var tops := {}
	var top := 0.0
	for row: int in rows:
		if row > 0 and gapped.has(row):
			top += TIER_GAP
		tops[row] = top
		top += _node_size.y + ROW_GAP
	return tops


## Whether the line from the parent to the child runs down beside their column in a lane:
## they share a column and a branch.
func _lanes_line(parent_id: String, child_id: String, cells: Dictionary) -> bool:
	var same_column := (cells[parent_id] as Vector2i).x == (cells[child_id] as Vector2i).x
	return same_column and _branch_of[parent_id] == _branch_of[child_id]


func _add_node(entry: Dictionary, at: Vector2) -> void:
	var button := Button.new()
	button.name = entry["id"]
	button.position = at
	button.size = _node_size
	button.custom_minimum_size = _node_size
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.clip_text = true
	button.theme_type_variation = _theme_type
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
	style.set_content_margin_all(_padding)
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


func _draw_parent_line(parent_id: String, child_id: String, line: Dictionary) -> void:
	_canvas.draw_polyline(parent_line(parent_id, child_id), line["color"], line["width"])


## The corners of the line from a parent to a child. A child in its parent's column and
## branch gets a line down the column's left side, inside the branch, so the line does not
## run through the traits between them. Any other child gets a straight line.
func parent_line(parent_id: String, child_id: String) -> PackedVector2Array:
	var parent := (_buttons[parent_id] as Button).get_rect()
	var child := (_buttons[child_id] as Button).get_rect()
	var same_branch: bool = _branch_of[parent_id] == _branch_of[child_id]
	if same_branch and is_equal_approx(parent.position.x, child.position.x):
		var side_x := side_line_x(parent_id)
		return PackedVector2Array(
			[
				Vector2(parent.position.x, parent.get_center().y),
				Vector2(side_x, parent.get_center().y),
				Vector2(side_x, child.get_center().y),
				Vector2(child.position.x, child.get_center().y),
			]
		)
	var from := Vector2(parent.get_center().x, parent.end.y)
	var to := Vector2(child.get_center().x, child.position.y)
	# A parent in a lower shelf: the line runs up from its top.
	if parent.position.y > child.position.y:
		from.y = parent.position.y
		to.y = child.end.y
	return PackedVector2Array([from, to])


func _draw_exclusive_pair(layer: Control, first_id: String, second_id: String) -> void:
	var points := exclusive_pair_line(first_id, second_id)
	for index: int in points.size() - 1:
		layer.draw_dashed_line(
			points[index], points[index + 1], EXCLUSIVE_COLOR, EXCLUSIVE_WIDTH, EXCLUSIVE_DASH
		)
	# The middle of a straight line, or of the first part that runs down a column gap.
	var middle := (points[0] + points[1]) / 2 if points.size() == 2 else (points[1] + points[2]) / 2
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


## The corners of the dashed line between two exclusive traits. Two side by side in one
## row get a straight line between the sides that face each other. Any other two get a
## line down the right side of the left one, or of both when they share a column, so that
## it does not run over the traits between them: a pair may be split over two branches.
## When that line would cross a trait in a column between them, it crosses over in the row
## gap under the upper one, which no trait reaches, and runs up or down the left side of
## the right one.
func exclusive_pair_line(first_id: String, second_id: String) -> Array[Vector2]:
	var points := _pair_line_right_of_left(first_id, second_id)
	# In one column the line ends on the right side, and nothing lies between.
	var one_column := points[-1].x < points[1].x
	if points.size() == 2 or one_column or not _runs_over_a_trait(points, [first_id, second_id]):
		return points
	var first := (_buttons[first_id] as Button).get_rect()
	var second := (_buttons[second_id] as Button).get_rect()
	var gap_y := minf(first.end.y, second.end.y) + ROW_GAP / 2.0
	var right_x := points[-1].x - PAIR_SIDE_OFFSET
	return [
		points[0],
		points[1],
		Vector2(points[1].x, gap_y),
		Vector2(right_x, gap_y),
		Vector2(right_x, points[-1].y),
		points[-1],
	]


func _runs_over_a_trait(points: Array[Vector2], ends: Array[String]) -> bool:
	for index: int in points.size() - 1:
		var segment := Rect2(points[index], Vector2.ZERO).expand(points[index + 1])
		for id: String in _buttons:
			# Shrunk, so a segment along a trait's edge does not count.
			var inside := (_buttons[id] as Button).get_rect().grow(-1)
			if not ends.has(id) and inside.intersects(segment, true):
				return true
	return false


func _pair_line_right_of_left(first_id: String, second_id: String) -> Array[Vector2]:
	var first := (_buttons[first_id] as Button).get_rect()
	var second := (_buttons[second_id] as Button).get_rect()
	if second.position.x < first.position.x:
		var swap := first
		first = second
		second = swap
	var first_side := Vector2(first.end.x, first.get_center().y)
	var second_side := Vector2(second.position.x, second.get_center().y)
	if is_equal_approx(first.position.x, second.position.x):
		second_side.x = second.end.x
	elif is_equal_approx(first.position.y, second.position.y):
		return [first_side, second_side]
	var side_x := first.end.x + PAIR_SIDE_OFFSET
	return [first_side, Vector2(side_x, first_side.y), Vector2(side_x, second_side.y), second_side]


## A line through each line of the name, which the button shows above its state line.
func _draw_strike(strike: Control, button: Button, trait_name: String) -> void:
	var font := button.get_theme_font("font")
	var width := _node_size.x - 2 * _padding
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var name_size := font.get_multiline_string_size(
		trait_name, HORIZONTAL_ALIGNMENT_CENTER, width, _font_size, -1, flags
	)
	var line_height := font.get_height(_font_size)
	var name_lines := maxi(roundi(name_size.y / line_height), 1)
	var top := (_node_size.y - (name_lines + 1) * line_height) / 2
	var left := (_node_size.x - name_size.x) / 2
	for line: int in name_lines:
		var y := top + (line + 0.5) * line_height
		strike.draw_line(
			Vector2(left, y),
			Vector2(left + name_size.x, y),
			LOOKS[GameState.NodeState.CLOSED]["text"],
			STRIKE_WIDTH
		)
