## The Hints panel of the map screen: every hint of TurnHint.all, one per line. It is a
## glass popup over the screen, and closes on Close or a tap beside it.
##
##   var panel: Control = HintPanel.new()
##   add_child(panel)
##   panel.show_hints(TurnHint.all(game))
##   panel.open()
extends Control

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")

const TITLE := "Hints"
const NOTHING := "Nothing needs doing now."

var _list: VBoxContainer


func _init() -> void:
	name = "HintPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, TITLE, "CloseButton", close)
	var scroll := ScrollContainer.new()
	scroll.name = "HintScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "HintList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", FullScreenSheet.SEPARATION)
	scroll.add_child(_list)
	DragScroll.attach(scroll)
	show_hints([] as Array[String])


## One line for each hint, or NOTHING without hints.
func show_hints(hints: Array[String]) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.free()
	for text: String in hints if not hints.is_empty() else [NOTHING] as Array[String]:
		var line := Label.new()
		line.text = text
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(line)


## The lines shown now, in order.
func lines() -> Array[String]:
	var texts: Array[String] = []
	for line: Label in _list.get_children():
		texts.append(line.text)
	return texts


func open() -> void:
	show()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()
