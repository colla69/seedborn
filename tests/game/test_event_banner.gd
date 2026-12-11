extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const EventBanner := preload("res://src/game/event_banner.gd")

const LONG_TEXT := (
	"A very, very long event name that no phone could ever show on one line, not even"
	+ " with the smallest font: 3 years left"
)


## A long event text wraps, the banner grows with it, and the text keeps clear of the
## changes on the right.
func test_a_long_banner_wraps_its_text_beside_the_changes() -> void:
	var phone := _phone_with_banners(["Quake: 2 years left", LONG_TEXT])
	await Phone.lay_out()
	var short: Button = _column(phone).get_child(0)
	var banner: Button = _column(phone).get_child(1)
	var text: Label = banner.find_child("Text", true, false)
	var changes: Control = banner.find_child("Changes", true, false)
	assert_true(text.get_line_count() > 1, "the text wraps")
	assert_true(banner.size.y > short.size.y, "the banner grows with its text")
	assert_true(banner.get_global_rect().encloses(text.get_global_rect()), "text in the banner")
	assert_true(
		text.get_global_rect().end.x <= changes.global_position.x,
		(
			"the text ends at %s, the changes start at %s"
			% [text.get_global_rect().end.x, changes.global_position.x]
		)
	)
	assert_true(changes.size.x > 0, "the changes show")
	phone.free()


func test_a_one_line_banner_is_its_text_and_the_margins_tall() -> void:
	var phone := _phone_with_banners(["Quake: 2 years left"])
	await Phone.lay_out()
	var banner: Button = _column(phone).get_child(0)
	var text: Label = banner.find_child("Text", true, false)
	assert_eq(text.get_line_count(), 1, "one line")
	var line: float = text.get_line_height()
	assert_true(
		banner.size.y <= line + 2 * EventBanner.BANNER_TEXT_MARGIN + Phone.SLACK,
		"a one-line banner is %s px for a %s px line" % [banner.size.y, line]
	)
	phone.free()


## The text and the changes lie over the button, so each of them lets taps through. The
## changes pass taps on, rather than ignore them, so their icons name themselves on hover.
func test_every_layer_over_a_banner_lets_taps_through() -> void:
	var banner := EventBanner.build("Quake: 2 years left", {"gravity": 1})
	var layers: Array[Node] = banner.find_children("*", "Control", true, false)
	assert_true(layers.size() >= 4, "content, row, text and changes")
	for layer: Node in layers:
		# The changes' own scroll bar stays hidden: scroll_active is off.
		if layer is ScrollBar:
			continue
		var expected := Control.MOUSE_FILTER_IGNORE
		if layer.name == "Changes":
			expected = Control.MOUSE_FILTER_PASS
		assert_eq((layer as Control).mouse_filter, expected, layer.name)
	banner.free()


func _phone_with_banners(texts: Array[String]) -> SubViewport:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	for text: String in texts:
		column.add_child(EventBanner.build(text, {"gravity": 1, "light": -2}))
	var phone := SubViewport.new()
	phone.size = Phone.SIZE
	phone.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	(Engine.get_main_loop() as SceneTree).root.add_child(phone)
	return phone


func _column(phone: SubViewport) -> Control:
	return phone.get_child(0)
