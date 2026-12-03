## The History panel of the map screen: the whole story the narrator has told so far,
## oldest first like a book, one paragraph for each turn. It is an opaque sheet over the
## whole screen that slides in from the right, opens scrolled to the newest text at the
## bottom, and closes on Close. A region's name in the text is a link: a tap on it closes
## the panel and sends region_chosen.
##
##   var panel: Control = HistoryPanel.new()
##   add_child(panel)
##   panel.region_chosen.connect(_highlight)
##   panel.open(game)
extends Control

signal region_chosen(region_id: int)

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const Narration := preload("res://src/story/narration.gd")

const SLIDE_SECONDS := 0.25
const PARAGRAPH_GAP := 16
## The color of a region's name, so the player sees it can be tapped.
const LINK_COLOR := Color(0.55, 0.8, 1.0)

var _sheet: PanelContainer
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	name = "HistoryPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, "History", "HistoryCloseButton", close)
	_sheet = get_node("Sheet")
	_scroll = ScrollContainer.new()
	_scroll.name = "HistoryScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "HistoryList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", PARAGRAPH_GAP)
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
		create_tween().tween_property(_sheet, "position:x", 0.0, SLIDE_SECONDS).from(size.x)


func close() -> void:
	hide()


func _scroll_to_bottom() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


## One paragraph for each turn that told something, oldest first.
func _fill(game: RefCounted) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var sentences: Array[String] = []
	var paragraph_turn := -1
	for beat: Dictionary in game.story:
		if beat["turn"] != paragraph_turn and not sentences.is_empty():
			_list.add_child(_paragraph(sentences))
			sentences = []
		paragraph_turn = beat["turn"]
		sentences.append(_sentence(beat, game.narration.region_of(beat)))
	if not sentences.is_empty():
		_list.add_child(_paragraph(sentences))


## The beat's text as BBCode. When it tells of a region, the region's name in it is a
## link, so a tap can show the region; the whole sentence is, if the name is not in it.
static func _sentence(beat: Dictionary, region_id: int) -> String:
	var text: String = beat["text"].replace("[", "[lb]")
	if region_id == Narration.NO_REGION:
		return text
	var region_name: String = beat["slots"].get("region", "")
	var at := text.find(region_name) if not region_name.is_empty() else -1
	if at < 0:
		return _link(region_id, text)
	var after := at + region_name.length()
	return text.left(at) + _link(region_id, region_name) + text.substr(after)


static func _link(region_id: int, text: String) -> String:
	return "[url=%d][color=#%s]%s[/color][/url]" % [region_id, LINK_COLOR.to_html(false), text]


func _paragraph(sentences: Array[String]) -> RichTextLabel:
	var paragraph := RichTextLabel.new()
	paragraph.bbcode_enabled = true
	paragraph.fit_content = true
	paragraph.scroll_active = false
	paragraph.meta_underlined = false
	paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paragraph.text = " ".join(sentences)
	paragraph.meta_clicked.connect(_on_region_link_clicked)
	return paragraph


func _on_region_link_clicked(meta: Variant) -> void:
	close()
	region_chosen.emit(int(str(meta)))
