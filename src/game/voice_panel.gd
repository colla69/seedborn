## The Voice panel of the map screen: the narrator's voice on or off, and its speed from
## 1× to 1.5×. It is an opaque sheet over the whole screen, and closes on Close. Each
## change goes to the voice player at once, which saves it.
##
##   var panel: Control = VoicePanel.new()
##   add_child(panel)
##   panel.open(get_tree().root.get_node("Voice"))
extends Control

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const VoiceSettings := preload("res://src/audio/voice_settings.gd")

const SPEED_STEP := 0.05
const ROW_HEIGHT := FullScreenSheet.ROW_HEIGHT
const SWITCH_WIDTH := 136
## The slider's track, thick enough to see and aim at.
const TRACK_HEIGHT := 12
const TRACK_COLOR := Color(0.4, 0.4, 0.43)
const FILL_COLOR := Color(0.55, 0.8, 1.0)
const GRABBER_SIZE := 44

var _player: Node
var _toggle: Button
var _speed_label: Label
var _slider: HSlider


func _init() -> void:
	name = "VoicePanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, "Voice", "CloseButton", close)
	column.add_child(_switch_row())
	_speed_label = Label.new()
	_speed_label.name = "SpeedLabel"
	column.add_child(_speed_label)
	_slider = HSlider.new()
	_slider.name = "SpeedSlider"
	_slider.min_value = VoiceSettings.MIN_SPEED
	_slider.max_value = VoiceSettings.MAX_SPEED
	_slider.step = SPEED_STEP
	_slider.custom_minimum_size.y = ROW_HEIGHT
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_slider(_slider)
	_slider.value_changed.connect(_on_speed_changed)
	column.add_child(_slider)


## Shows the player's settings. player is the voice player, voice_player.gd.
func open(player: Node) -> void:
	_player = player
	_toggle.set_pressed_no_signal(player.settings.enabled)
	_show_switch(player.settings.enabled)
	_slider.set_value_no_signal(player.settings.speed)
	_show_speed(player.settings.speed)
	show()


func close() -> void:
	hide()


## "Read the story aloud" and a switch the size of a button, showing On or Off.
func _switch_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = "Read the story aloud"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_toggle = Button.new()
	_toggle.name = "VoiceToggle"
	_toggle.toggle_mode = true
	_toggle.custom_minimum_size = Vector2(SWITCH_WIDTH, ROW_HEIGHT)
	var on_style := StyleBoxFlat.new()
	on_style.bg_color = FILL_COLOR
	on_style.set_corner_radius_all(4)
	_toggle.add_theme_stylebox_override("pressed", on_style)
	_toggle.add_theme_stylebox_override("hover_pressed", on_style)
	_toggle.add_theme_color_override("font_pressed_color", Color.BLACK)
	_toggle.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
	_toggle.toggled.connect(_on_toggled)
	row.add_child(_toggle)
	return row


static func _style_slider(slider: HSlider) -> void:
	slider.add_theme_stylebox_override("slider", _track(TRACK_COLOR))
	slider.add_theme_stylebox_override("grabber_area", _track(FILL_COLOR))
	slider.add_theme_stylebox_override("grabber_area_highlight", _track(FILL_COLOR))
	var grabber := _grabber()
	slider.add_theme_icon_override("grabber", grabber)
	slider.add_theme_icon_override("grabber_highlight", grabber)


static func _track(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_top = TRACK_HEIGHT / 2.0
	style.content_margin_bottom = TRACK_HEIGHT / 2.0
	style.set_corner_radius_all(roundi(TRACK_HEIGHT / 2.0))
	return style


## A white disc, drawn as a radial gradient with a hard edge.
static func _grabber() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.95, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GRABBER_SIZE
	texture.height = GRABBER_SIZE
	return texture


func _on_toggled(on: bool) -> void:
	_player.set_enabled(on)
	_show_switch(on)


func _show_switch(on: bool) -> void:
	_toggle.text = "On" if on else "Off"


func _on_speed_changed(speed: float) -> void:
	_player.set_speed(speed)
	_show_speed(speed)


func _show_speed(speed: float) -> void:
	_speed_label.text = "Speed: %.2f×" % speed
