## The panel on the map after the species died out: its last passage, and how it happened,
## from end_info.gd. The explanation always shows in full. A last passage too long for the
## phone scrolls up and down in its own box.
extends ColorRect

const EndInfo := preload("res://src/game/end_info.gd")
const Narration := preload("res://src/story/narration.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")

## The most the last passage takes on the panel. A longer one scrolls.
const STORY_MAX_HEIGHT := 400.0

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
	show()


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
