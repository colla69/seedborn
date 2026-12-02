## The History panel of the map screen: the whole story the narrator has told so far,
## oldest first like a book, with a new paragraph where a new thread opens. It opens
## scrolled to the newest text at the bottom, slides in from the right over most of the
## screen and closes on Close or on a tap beside it. A tap on a sentence about a region
## closes it and sends region_chosen.
##
##   var panel: Control = HistoryPanel.new()
##   add_child(panel)
##   panel.region_chosen.connect(_highlight)
##   panel.open(game)
extends Control

signal region_chosen(region_id: int)

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const Narration := preload("res://src/story/narration.gd")

## The share of the screen's width the panel covers.
const WIDTH_SHARE := 0.85
const SLIDE_SECONDS := 0.25
## The 88 px a thumb needs, about 48 dp on a phone.
const ROW_HEIGHT := 88
## Added to the default font's line, so the paragraphs read apart.
const LINE_GAP := 16
const DIM_COLOR := Color(0, 0, 0, 0.5)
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
	_list.add_theme_constant_override("separation", 16)
	_scroll.add_child(_list)
	DragScroll.attach(_scroll)
	# The paragraphs get their height only once laid out, so the scroll range grows after
	# open(). The content changes only there, so following it keeps the newest text shown.
	_scroll.get_v_scroll_bar().changed.connect(_scroll_to_bottom)


## Fills the panel with game.story and slides in.
func open(game: RefCounted) -> void:
	_fill(game)
	show()
	_scroll_to_bottom()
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
	close_button.custom_minimum_size = Vector2(136, ROW_HEIGHT)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	return header


func _scroll_to_bottom() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


## One paragraph for each thread that opens, oldest first.
func _fill(game: RefCounted) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var sentences: Array[String] = []
	for beat: Dictionary in game.story:
		if Narration.starts_thread(beat) and not sentences.is_empty():
			_list.add_child(_paragraph(sentences))
			sentences = []
		sentences.append(_sentence(beat, game.narration.region_of(beat)))
	if not sentences.is_empty():
		_list.add_child(_paragraph(sentences))


## The beat's text as BBCode: a link when it tells of a region, so a tap can show it.
static func _sentence(beat: Dictionary, region_id: int) -> String:
	var text: String = beat["text"].replace("[", "[lb]")
	if region_id == Narration.NO_REGION:
		return text
	return "[url=%d]%s[/url]" % [region_id, text]


func _paragraph(sentences: Array[String]) -> RichTextLabel:
	var paragraph := RichTextLabel.new()
	paragraph.bbcode_enabled = true
	paragraph.fit_content = true
	paragraph.scroll_active = false
	paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The region sentences are the tap targets, so each line gets the height a finger needs.
	paragraph.add_theme_constant_override("line_separation", LINE_GAP)
	paragraph.text = " ".join(sentences)
	paragraph.meta_clicked.connect(_on_region_link_clicked)
	return paragraph


func _on_region_link_clicked(meta: Variant) -> void:
	close()
	region_chosen.emit(int(str(meta)))
