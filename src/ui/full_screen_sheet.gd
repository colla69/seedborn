## A popup of very dark glass over the screen below its top bar, with a title and an X at
## the top right. A light dim lies behind it over the whole screen, the bar included, and a
## tap on the dim closes the popup as the X does. The popup is never wider than MAX_WIDTH
## and stays centred on a wider window. A panel fills the returned column below the title
## row. keep_below() lets the popups start below the bar, which stays readable under the dim.
##
##   var column := FullScreenSheet.build(self, "Voice", "CloseButton", close)
##   column.add_child(my_slider)
##   FullScreenSheet.keep_below(%TopBar, [self])
##   # in open():
##   FullScreenSheet.fade_in(self)
extends RefCounted

const CloseButton := preload("res://src/ui/close_button.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

## The 88 px a thumb needs, about 48 dp on a phone.
const ROW_HEIGHT := 88
const DIM := Color(0, 0, 0, 0.35)
## The gap between the popup and the edges of the area below the top bar.
const GAP := 16
const MAX_WIDTH := 720
const FADE_SECONDS := 0.15
## Inside the popup, around its column.
const MARGIN_TOP := 16
const MARGIN_SIDE := 24
const MARGIN_BOTTOM := 32
const SEPARATION := 16
## The room around the text of strip_glass(): left and right, then above and below.
const STRIP_SIDE := 16
const STRIP_TOP := 8


## Adds a popup named "Sheet" to panel, with a title row, and returns the column inside it.
static func build(
	panel: Control, title: String, close_name: String, on_close: Callable
) -> VBoxContainer:
	var sheet := popup(panel, on_close)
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


## Adds the dim named "Dim" and an empty popup named "Sheet" to panel, a control that fills
## the screen, and returns the popup. A tap on the dim calls on_close. The
## dim and the popup take every tap, so none reaches the screen beneath.
static func popup(panel: Control, on_close: Callable) -> PanelContainer:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	# A swipe that starts on the dim is a scroll, so only a press that barely moves closes.
	var press_at: Array[Vector2] = [Vector2.INF]
	dim.gui_input.connect(
		func(event: InputEvent) -> void:
			var button := event as InputEventMouseButton
			if button == null or button.button_index != MOUSE_BUTTON_LEFT:
				return
			if button.pressed:
				press_at[0] = button.global_position
			elif button.global_position.distance_to(press_at[0]) <= DragScroll.DRAG_THRESHOLD:
				press_at[0] = Vector2.INF
				on_close.call()
	)
	panel.add_child(dim)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.add_theme_stylebox_override("panel", glass())
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_bottom = 1.0
	sheet.offset_top = GAP
	sheet.offset_bottom = -GAP
	panel.add_child(sheet)
	var fit := func() -> void:
		var width := clampf(panel.size.x - 2 * GAP, 0.0, MAX_WIDTH)
		sheet.offset_left = -width / 2.0
		sheet.offset_right = width / 2.0
	panel.resized.connect(fit)
	fit.call()
	return sheet


## Fades panel in, once it is shown.
static func fade_in(panel: Control) -> void:
	if not panel.is_inside_tree():
		return
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, FADE_SECONDS)


## Moves the top of the popup named "Sheet" in each cover, a control that fills the screen,
## to GAP below bar, now and whenever the bar changes its size or place, also when a
## container around it moves. The cover and its dim keep the whole screen.
static func keep_below(bar: Control, covers: Array[Control]) -> void:
	var fit := func() -> void:
		for cover: Control in covers:
			var sheet: Control = cover.get_node("Sheet")
			var top := cover.get_parent_control().get_global_rect().position.y
			# Only a change is written, so a sheet that moves its siblings cannot refit forever.
			var offset := bar.get_global_rect().end.y - top + GAP
			if sheet.offset_top != offset:
				sheet.offset_top = offset
	var moving := bar
	while moving != null:
		moving.item_rect_changed.connect(fit)
		moving = moving.get_parent_control()
	fit.call()


## Very dark glass in the planet's colour with its foam lines: almost opaque, with the
## screen beneath only just showing through.
static func glass() -> StyleBox:
	var palette := PlanetPalette.current()
	return PlanetPalette.box(palette["glass"], palette["foam"], PlanetPalette.PANEL_RADIUS, 0)


## glass() for a thin strip of text, such as the map's story line: STRIP_SIDE of room
## left and right of the text, STRIP_TOP above and below.
static func strip_glass() -> StyleBox:
	var style := glass()
	style.content_margin_left = STRIP_SIDE
	style.content_margin_right = STRIP_SIDE
	style.content_margin_top = STRIP_TOP
	style.content_margin_bottom = STRIP_TOP
	return style


static func _header(title: String, close_name: String, on_close: Callable) -> HBoxContainer:
	var header := HBoxContainer.new()
	var label := Label.new()
	label.name = "Title"
	label.text = title
	label.theme_type_variation = &"TitleLabel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	var close_button := CloseButton.new()
	close_button.name = close_name
	close_button.pressed.connect(on_close)
	header.add_child(close_button)
	return header
