## The panel on the map after the species died out: its last passage, and how it happened,
## from end_info.gd, and the traits that could have helped, each a button to the tree. The
## explanation always shows in full. A last passage too long for the phone scrolls up and
## down in its own box.
extends ColorRect

## The player tapped a trait that could have helped.
signal trait_tapped(trait_id: String)

const EndInfo := preload("res://src/game/end_info.gd")
const Narration := preload("res://src/story/narration.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const TapGuard := preload("res://src/ui/tap_guard.gd")

## The most the last passage takes on the panel. A longer one scrolls.
const STORY_MAX_HEIGHT := 400.0
const BUTTON_HEIGHT := 88.0

@onready var _story_scroll: ScrollContainer = %EndStoryScroll
@onready var _story: Label = %EndStory
@onready var _panel: Control = $Center/Panel


func _ready() -> void:
	DragScroll.attach(_story_scroll)


func show_for(game: RefCounted) -> void:
	%EndTitle.text = "The %s have died out" % game.species_name
	_fill(_story, Narration.text_of(game.last_story))
	_story_scroll.visible = _story.visible
	_fill(%EndFall, EndInfo.fall_text(game))
	_fill(%EndCauses, EndInfo.causes_text(game))
	_fill(%EndWhy, EndInfo.why_text(game))
	_story_scroll.custom_minimum_size.y = minf(_story_height(), STORY_MAX_HEIGHT)
	_story_scroll.scroll_vertical = 0
	_show_missed(game)
	show()
	for button: BaseButton in %EndMissed.get_children():
		TapGuard.hold(button)


## One button for each trait of decline.gd's missed(), under its heading; neither without.
func _show_missed(game: RefCounted) -> void:
	var list: Container = %EndMissed
	for old: Node in list.get_children():
		list.remove_child(old)
		old.queue_free()
	for remedy: Dictionary in game.decline.missed(game):
		var button := Button.new()
		button.text = EndInfo.missed_text(game, remedy)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = BUTTON_HEIGHT
		button.pressed.connect(trait_tapped.emit.bind(remedy["entry"]["id"]))
		list.add_child(button)
	list.visible = list.get_child_count() > 0
	%EndMissedTitle.visible = list.visible


static func _fill(label: Label, text: String) -> void:
	label.text = text
	label.visible = not text.is_empty()


## The height of the whole passage at the panel's width. A container learns it only a
## frame later, and the box must have it as it shows.
func _story_height() -> float:
	var width := (
		_panel.custom_minimum_size.x - _panel.get_theme_stylebox("panel").get_minimum_size().x
	)
	var font := _story.get_theme_font("font")
	var font_size := _story.get_theme_font_size("font_size")
	var size_of := font.get_multiline_string_size(
		_story.text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size
	)
	var lines := ceilf(size_of.y / font.get_height(font_size))
	return lines * (font.get_height(font_size) + _story.get_theme_constant("line_spacing"))
