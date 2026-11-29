## The History panel of the map screen: the game's history, newest first under "Turn N"
## headings. It slides in from the right over most of the screen and closes on Close or on
## a tap beside it. A tap on an entry about a region closes it and sends region_chosen.
##
##   var panel: Control = HistoryPanel.new()
##   add_child(panel)
##   panel.region_chosen.connect(_highlight)
##   panel.open(game.history)
extends Control

signal region_chosen(region_id: int)

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const GameState := preload("res://src/game/game_state.gd")

## The share of the screen's width the panel covers.
const WIDTH_SHARE := 0.85
const SLIDE_SECONDS := 0.25
## Above the 48 px a finger needs.
const ROW_HEIGHT := 64
const DIM_COLOR := Color(0, 0, 0, 0.5)
const HEADING_COLOR := Color(1, 0.8, 0.4)
## Room for a phone's status bar at the top, as on the map screen.
const MARGIN_TOP := 64
const MARGIN_SIDE := 16
const MARGIN_BOTTOM := 32

var _sheet: PanelContainer
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	name = "HistoryPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.anchor_left = 1.0 - WIDTH_SHARE
	add_child(_sheet)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", MARGIN_SIDE)
	margin.add_theme_constant_override("margin_right", MARGIN_SIDE)
	margin.add_theme_constant_override("margin_top", MARGIN_TOP)
	margin.add_theme_constant_override("margin_bottom", MARGIN_BOTTOM)
	_sheet.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	margin.add_child(column)
	column.add_child(_header())
	_scroll = ScrollContainer.new()
	_scroll.name = "HistoryScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "HistoryList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	DragScroll.attach(_scroll)


## Fills the list from history, oldest first as GameState keeps it, and slides in.
func open(history: Array[Dictionary]) -> void:
	_fill(history)
	show()
	_scroll.scroll_vertical = 0
	if is_inside_tree():
		var rest := size.x * (1.0 - WIDTH_SHARE)
		create_tween().tween_property(_sheet, "position:x", rest, SLIDE_SECONDS).from(size.x)


func close() -> void:
	hide()


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	# The sheet takes the taps on itself, so a tap that arrives here is beside it.
	if press != null and press.pressed:
		accept_event()
		close()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM_COLOR)


func _header() -> HBoxContainer:
	var header := HBoxContainer.new()
	var title := Label.new()
	title.text = "History"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.name = "HistoryCloseButton"
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(160, ROW_HEIGHT)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	return header


## Newest first: the turns from the last back, and in each turn its entries from the last.
func _fill(history: Array[Dictionary]) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var shown_turn := -1
	for index: int in range(history.size() - 1, -1, -1):
		var entry: Dictionary = history[index]
		if entry["turn"] != shown_turn:
			shown_turn = entry["turn"]
			_list.add_child(_heading(shown_turn))
		_list.add_child(_row(entry))


func _heading(turn_number: int) -> Label:
	var heading := Label.new()
	heading.text = "Turn %d" % turn_number
	heading.add_theme_color_override("font_color", HEADING_COLOR)
	return heading


## A button for an entry about a region, so a tap can show it; a label for the others.
func _row(entry: Dictionary) -> Control:
	var region_id: int = entry["region"]
	if region_id == GameState.NO_REGION:
		var label := Label.new()
		label.text = entry["text"]
		label.theme_type_variation = &"SmallLabel"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return label
	var button := Button.new()
	button.text = entry["text"]
	button.theme_type_variation = &"SmallButton"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	button.pressed.connect(_on_region_entry_pressed.bind(region_id))
	return button


func _on_region_entry_pressed(region_id: int) -> void:
	close()
	region_chosen.emit(region_id)
