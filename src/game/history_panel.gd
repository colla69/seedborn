## The History panel of the map screen: the book so far, the same text as the end book
## written up to now, in its paragraphs. It is written anew each time it opens. It is a
## glass popup over the screen that fades in, opens scrolled to the newest text at the
## bottom, and closes on Close or a tap beside it. In a sentence about a region, the
## region's name is a link: a tap on it closes the panel and sends region_chosen.
##
##   var panel: Control = HistoryPanel.new()
##   add_child(panel)
##   panel.region_chosen.connect(_highlight)
##   panel.open(game)
extends Control

signal region_chosen(region_id: int)

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const Book := preload("res://src/story/book.gd")

const PARAGRAPH_GAP := 16
## The color of a region's name, so the player sees it can be tapped.
const LINK_COLOR := Color(0.55, 0.8, 1.0)

var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	name = "HistoryPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, "History", "HistoryCloseButton", close)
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


## Fills the panel with the book of game so far and fades in.
func open(game: RefCounted) -> void:
	_fill(game)
	show()
	_scroll_to_bottom()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()


func _scroll_to_bottom() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


## One label for each paragraph of the book, oldest first.
func _fill(game: RefCounted) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for paragraph: Array in Book.in_paragraphs(Book.sentences(game)):
		var texts: Array[String] = []
		for sentence: Dictionary in paragraph:
			texts.append(_sentence(sentence))
		_list.add_child(_paragraph(texts))


## The sentence's text as BBCode. When it tells of a region, the region's name in it is a
## link, so a tap can show the region; nothing is, if the name is not in it.
static func _sentence(sentence: Dictionary) -> String:
	var text: String = (sentence["text"] as String).replace("[", "[lb]")
	var region_name: String = sentence.get("region_name", "")
	if not sentence.has("region_id") or region_name.is_empty():
		return text
	var at := text.find(region_name)
	if at < 0:
		return text
	var after := at + region_name.length()
	return text.left(at) + _link(sentence["region_id"], region_name) + text.substr(after)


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
