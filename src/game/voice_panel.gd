## The Voice panel of the map screen: the narrator's voice on or off, its speed from 1×
## to 1.5×, and the device's text-to-speech voice. It is a glass popup over the screen,
## and closes on Close or a tap beside it. Each change goes to the voice player at once, which saves
## it.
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
const DEFAULT_VOICE_NAME := "Default"
## The gap between the voice list's rows, so each row is tall enough to tap.
const POPUP_ROW_GAP := 48
## The open voice list scrolls past this height, so it stays on a phone's screen.
const POPUP_MAX_HEIGHT := 1000

var _player: Node
var _toggle: Button
var _speed_label: Label
var _slider: HSlider
var _voice_list: OptionButton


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
	var voice_label := Label.new()
	voice_label.text = "Device voice"
	column.add_child(voice_label)
	_voice_list = OptionButton.new()
	_voice_list.name = "VoiceList"
	_voice_list.custom_minimum_size.y = ROW_HEIGHT
	_voice_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A device voice may have a long name, and the list must not widen the sheet.
	_voice_list.fit_to_longest_item = false
	_voice_list.clip_text = true
	var popup := _voice_list.get_popup()
	popup.add_theme_constant_override("v_separation", POPUP_ROW_GAP)
	popup.max_size.y = POPUP_MAX_HEIGHT
	_voice_list.item_selected.connect(_on_voice_picked)
	var voice_row := HBoxContainer.new()
	voice_row.add_child(_voice_list)
	var play := Button.new()
	play.name = "PlayButton"
	play.text = "Play"
	play.custom_minimum_size = Vector2(SWITCH_WIDTH, ROW_HEIGHT)
	play.pressed.connect(func() -> void: _player.play_sample())
	voice_row.add_child(play)
	column.add_child(voice_row)


## Shows the player's settings. player is the voice player, voice_player.gd. The voices
## are listed on each opening, since a browser may list them late.
func open(player: Node) -> void:
	_player = player
	_toggle.set_pressed_no_signal(player.settings.enabled)
	_show_switch(player.settings.enabled)
	_slider.set_value_no_signal(player.settings.speed)
	_show_speed(player.settings.speed)
	_list_voices(player.english_voices(), player.settings.voice)
	show()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()


## Default first, then each voice by name, with the voice's id as its metadata. A saved
## voice the device no longer lists shows as Default, as the speaker then uses Default.
func _list_voices(voices: Array[Dictionary], picked: String) -> void:
	_voice_list.clear()
	_voice_list.add_item(DEFAULT_VOICE_NAME)
	_voice_list.set_item_metadata(0, VoiceSettings.DEFAULT_VOICE)
	_voice_list.select(0)
	for voice: Dictionary in voices:
		var index := _voice_list.item_count
		_voice_list.add_item(str(voice["name"]))
		_voice_list.set_item_metadata(index, str(voice["id"]))
		if voice["id"] == picked:
			_voice_list.select(index)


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


func _on_voice_picked(index: int) -> void:
	_player.set_voice(str(_voice_list.get_item_metadata(index)))


func _show_speed(speed: float) -> void:
	_speed_label.text = "Speed: %.2f×" % speed
