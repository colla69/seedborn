## The "What's happening?" page of the map screen: the sections of Happening.sections, each
## a heading over its lines. A line is a card with a stripe of its kind, its text and its
## why; a tap on a line with a target sends line_chosen. It is a glass popup over the
## screen, and closes on Close or a tap beside it.
##
##   var panel: Control = HintPanel.new()
##   add_child(panel)
##   panel.show_sections(Happening.sections(game))
##   panel.line_chosen.connect(_go_to)
##   panel.open()
extends Control

signal line_chosen(line: Dictionary)

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")

const TITLE := "What's happening?"
const SUBTITLE := "Tap a line to go there"
const NOTHING := "Nothing needs doing now."

const HEADING_COLOR := Color("9be38a")
const HEADING_FONT_SIZE := 24
const CARD_COLOR := Color("2f3846")
const CARD_RADIUS := 12
const CARD_PADDING := 16
const STRIPE_WIDTH := 8
## Line kind → the colour of its stripe; a kind not listed has none.
const STRIPES := {
	"urgent": Color("ff6b5c"),
	"warning": Color("ffd34d"),
	"good": Color("9be38a"),
}
const WHY_COLOR := Color("a7b0bd")
const WHY_FONT_SIZE := 22
const ARROW := "›"

var _list: VBoxContainer


func _init() -> void:
	name = "HintPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, TITLE, "CloseButton", close)
	var subtitle := Label.new()
	subtitle.name = "Subtitle"
	subtitle.text = SUBTITLE
	subtitle.add_theme_color_override("font_color", WHY_COLOR)
	subtitle.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
	column.add_child(subtitle)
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
	show_sections([] as Array[Dictionary])


## A heading and the line cards of each section, or NOTHING without lines.
func show_sections(sections: Array[Dictionary]) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.free()
	if sections.is_empty():
		_list.add_child(_wrapped_label(NOTHING))
		return
	for section: Dictionary in sections:
		_list.add_child(_heading(section["title"]))
		for line: Dictionary in section["lines"]:
			_list.add_child(_card(line))


## The text of every line shown now, in order, or NOTHING.
func lines() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in _list.get_children():
		if child.has_meta("line"):
			texts.append(child.get_meta("line")["text"])
		elif child is Label and (child as Label).text == NOTHING:
			texts.append(NOTHING)
	return texts


func open() -> void:
	show()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()


func _heading(title: String) -> Label:
	var heading := Label.new()
	heading.text = title.to_upper()
	heading.add_theme_color_override("font_color", HEADING_COLOR)
	heading.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	return heading


## A rounded card with the line's stripe, text, why and, with a target, an arrow. A tap
## that barely moves sends line_chosen; a longer one is a scroll.
func _card(line: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("line", line)
	card.add_theme_stylebox_override("panel", _card_style(line["kind"]))
	var row := HBoxContainer.new()
	card.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_wrapped_label(line["text"]))
	var why := _wrapped_label(line["why"])
	why.add_theme_color_override("font_color", WHY_COLOR)
	why.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
	words.add_child(why)
	row.add_child(words)
	if line["target"].is_empty():
		return card
	var arrow := Label.new()
	arrow.text = ARROW
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.size_flags_vertical = Control.SIZE_FILL
	row.add_child(arrow)
	var press_at: Array[Vector2] = [Vector2.INF]
	card.gui_input.connect(
		func(event: InputEvent) -> void:
			var button := event as InputEventMouseButton
			if button == null or button.button_index != MOUSE_BUTTON_LEFT:
				return
			if button.pressed:
				press_at[0] = button.global_position
			elif button.global_position.distance_to(press_at[0]) <= DragScroll.DRAG_THRESHOLD:
				press_at[0] = Vector2.INF
				line_chosen.emit(line)
	)
	return card


func _card_style(kind: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.set_corner_radius_all(CARD_RADIUS)
	style.set_content_margin_all(CARD_PADDING)
	if STRIPES.has(kind):
		style.border_color = STRIPES[kind]
		style.border_width_left = STRIPE_WIDTH
	return style


func _wrapped_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
