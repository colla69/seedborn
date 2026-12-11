## An opaque sheet that covers the whole screen, with a title and a Close button at the
## top, so nothing of the screen beneath shows through its text. A panel fills the
## returned column below the title row.
##
##   var column := FullScreenSheet.build(self, "Voice", "CloseButton", close)
##   column.add_child(my_slider)
extends RefCounted

## The 88 px a thumb needs, about 48 dp on a phone.
const ROW_HEIGHT := 88
const CLOSE_WIDTH := 136
const BACKGROUND := Color(0.12, 0.12, 0.14, 1)
## Room for a phone's status bar at the top, as on the map screen.
const MARGIN_TOP := 64
const MARGIN_SIDE := 24
const MARGIN_BOTTOM := 32
const SEPARATION := 16


## Adds a full-screen sheet named "Sheet" to panel and returns the column inside it.
## The sheet takes every tap, so none reaches the screen beneath.
static func build(
	panel: Control, title: String, close_name: String, on_close: Callable
) -> VBoxContainer:
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.add_theme_stylebox_override("panel", background())
	panel.add_child(sheet)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", MARGIN_SIDE)
	margin.add_theme_constant_override("margin_right", MARGIN_SIDE)
	margin.add_theme_constant_override("margin_top", MARGIN_TOP)
	margin.add_theme_constant_override("margin_bottom", MARGIN_BOTTOM)
	sheet.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", SEPARATION)
	margin.add_child(column)
	column.add_child(_header(title, close_name, on_close))
	return column


static func background() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	return style


static func _header(title: String, close_name: String, on_close: Callable) -> HBoxContainer:
	var header := HBoxContainer.new()
	var label := Label.new()
	label.name = "Title"
	label.text = title
	label.theme_type_variation = &"TitleLabel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	var close_button := Button.new()
	close_button.name = close_name
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(CLOSE_WIDTH, ROW_HEIGHT)
	close_button.pressed.connect(on_close)
	header.add_child(close_button)
	return header
