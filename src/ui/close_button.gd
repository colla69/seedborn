## The X that closes a screen or a panel, always last in its row, at the top right. It has
## no style of its own, so the theme's button style reaches it.
##
##   var close := CloseButton.new()
##   close.pressed.connect(on_close)
##   row.add_child(close)
extends Button

const ICON := preload("res://assets/ui/close.svg")
## The 88 px a thumb needs, as FullScreenSheet.ROW_HEIGHT.
const SIDE := 88
const ICON_WIDTH := 32


func _init() -> void:
	icon = ICON
	text = ""
	tooltip_text = "Close"
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_constant_override("icon_max_width", ICON_WIDTH)
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_horizontal = SIZE_SHRINK_END
