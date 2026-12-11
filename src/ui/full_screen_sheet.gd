## An opaque sheet that covers the screen below its top bar, with a title and a Close
## button at the top, so nothing of the screen beneath shows through its text. A panel
## fills the returned column below the title row. keep_below() lets the panels start below
## the bar, so the bar stays visible and its buttons work while one is open.
##
##   var column := FullScreenSheet.build(self, "Voice", "CloseButton", close)
##   column.add_child(my_slider)
##   FullScreenSheet.keep_below(%TopBar, [self])
extends RefCounted

## The 88 px a thumb needs, about 48 dp on a phone.
const ROW_HEIGHT := 88
const CLOSE_WIDTH := 136
const BACKGROUND := Color(0.12, 0.12, 0.14, 1)
## Below the top bar, which keeps room for a phone's status bar above it.
const MARGIN_TOP := 16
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


## Moves the top of each cover, a control that fills the screen, to the bottom of bar, now
## and whenever the bar changes its size or place.
static func keep_below(bar: Control, covers: Array[Control]) -> void:
	var fit := func() -> void:
		for cover: Control in covers:
			var top := cover.get_parent_control().get_global_rect().position.y
			cover.offset_top = bar.get_global_rect().end.y - top
	bar.item_rect_changed.connect(fit)
	fit.call()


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
