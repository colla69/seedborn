## The Voice panel of the map screen: the narrator's voice on or off, and its speed from
## 1× to 1.5×. It lies over the screen, and closes on Close or on a tap beside it. Each
## change goes to the voice player at once, which saves it.
##
##   var panel: Control = VoicePanel.new()
##   add_child(panel)
##   panel.open(get_tree().root.get_node("Voice"))
extends Control

const VoiceSettings := preload("res://src/audio/voice_settings.gd")

const SPEED_STEP := 0.05
## The 88 px a thumb needs, about 48 dp on a phone.
const ROW_HEIGHT := 88
const DIM_COLOR := Color(0, 0, 0, 0.5)
const MARGIN := 24

var _player: Node
var _toggle: CheckButton
var _speed_label: Label
var _slider: HSlider


func _init() -> void:
	name = "VoicePanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.custom_minimum_size.x = 476
	center.add_child(sheet)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	sheet.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	margin.add_child(column)
	var title := Label.new()
	title.text = "Voice"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_toggle = CheckButton.new()
	_toggle.name = "VoiceToggle"
	_toggle.text = "Read the story aloud"
	_toggle.custom_minimum_size.y = ROW_HEIGHT
	_toggle.toggled.connect(_on_toggled)
	column.add_child(_toggle)
	_speed_label = Label.new()
	_speed_label.name = "SpeedLabel"
	column.add_child(_speed_label)
	_slider = HSlider.new()
	_slider.name = "SpeedSlider"
	_slider.min_value = VoiceSettings.MIN_SPEED
	_slider.max_value = VoiceSettings.MAX_SPEED
	_slider.step = SPEED_STEP
	_slider.custom_minimum_size.y = ROW_HEIGHT
	_slider.value_changed.connect(_on_speed_changed)
	column.add_child(_slider)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Close"
	close_button.custom_minimum_size.y = ROW_HEIGHT
	close_button.pressed.connect(close)
	column.add_child(close_button)


## Shows the player's settings. player is the voice player, voice_player.gd.
func open(player: Node) -> void:
	_player = player
	_toggle.set_pressed_no_signal(player.settings.enabled)
	_slider.set_value_no_signal(player.settings.speed)
	_show_speed(player.settings.speed)
	show()


func close() -> void:
	hide()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM_COLOR)


## A tap beside the sheet closes the panel.
func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed:
		close()
		accept_event()


func _on_toggled(on: bool) -> void:
	_player.set_enabled(on)


func _on_speed_changed(speed: float) -> void:
	_player.set_speed(speed)
	_show_speed(speed)


func _show_speed(speed: float) -> void:
	_speed_label.text = "Speed: %.2f×" % speed
