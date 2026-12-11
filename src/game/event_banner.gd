## A banner on the map for an event that strikes or comes: its text on the left, wrapped
## if it does not fit on one line, and the event's changes as icons on the right. It is
## only as tall as its text and BANNER_TEXT_MARGIN above and below (decided 11 Dec 2026).
##
##   var banner := EventBanner.build("Quake: 2 years left", modifiers)
##   banner.pressed.connect(show_event)
##   %EventBanners.add_child(banner)
extends RefCounted

const ConditionIcons := preload("res://src/ui/condition_icons.gd")

## Room between the text and the banner's left edge, between the text and the changes,
## and between the changes and the right edge.
const BANNER_PADDING := 16
## Room above and below the text.
const BANNER_TEXT_MARGIN := 8
## Marks a banner for the phone tests: it spans the column, so it may be lower than a
## button, as tall as its text.
const NOTICE_META := &"notice"


## A Button cannot wrap its text around the changes, so it shows no text of its own: a
## row of a wrapping label and the changes lies over it, lets taps through, and sets the
## banner's height.
static func build(text: String, modifiers: Dictionary) -> Button:
	var banner := Button.new()
	banner.set_meta(NOTICE_META, true)
	var content := MarginContainer.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", BANNER_PADDING)
	content.add_theme_constant_override("margin_right", BANNER_PADDING)
	content.add_theme_constant_override("margin_top", BANNER_TEXT_MARGIN)
	content.add_theme_constant_override("margin_bottom", BANNER_TEXT_MARGIN)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", BANNER_PADDING)
	row.add_child(_text(text))
	row.add_child(_changes(modifiers))
	content.add_child(row)
	banner.add_child(content)
	# Deferred, so the row has given the label its width: before that, the label wraps
	# after every word, pushes the screen past its bottom for a frame, and the covers keep
	# the wrong top (FullScreenSheet.keep_below).
	content.minimum_size_changed.connect(
		func() -> void:
			if banner.size.x > 0:
				banner.custom_minimum_size.y = content.get_combined_minimum_size().y,
		CONNECT_DEFERRED
	)
	return banner


static func _text(text: String) -> Label:
	var label := Label.new()
	label.name = "Text"
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## The event's changes as icons, such as "[sun] -1". A Button cannot show BBCode, so a
## label shows them and passes taps on to the banner. It takes the mouse itself so each
## icon names itself on hover.
static func _changes(modifiers: Dictionary) -> RichTextLabel:
	var changes := RichTextLabel.new()
	changes.name = "Changes"
	changes.bbcode_enabled = true
	changes.fit_content = true
	changes.scroll_active = false
	changes.autowrap_mode = TextServer.AUTOWRAP_OFF
	changes.mouse_filter = Control.MOUSE_FILTER_PASS
	changes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	changes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	changes.text = ConditionIcons.changes(modifiers)
	return changes
