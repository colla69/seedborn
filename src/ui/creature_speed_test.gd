## The Debug page that times the new creature drawing: it draws the three sample creatures
## one after the other, and under each picture shows the milliseconds from the start of the
## drawing until its pixels could be read back. Again draws them once more.
##
##   var page := CreatureSpeedTest.new()
##   debug_screen.add_child(page)
extends Control

const CreatureVolume := preload("res://src/render/creature_volume.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const WebTestHook := preload("res://src/ui/web_test_hook.gd")

const TITLE := "Creature speed test"
const CANNOT_DRAW := (
	"This renderer cannot draw the new creatures, so there is nothing to time. "
	+ "The rest of the game works as before."
)
const WAITING := "waiting"
const DRAWING := "drawing…"
const FAILED := "not drawn"
const WARMING := "preparing the shader…"
const NOTE := (
	"Each time runs from the start of the drawing until its pixels can be read back, "
	+ "and includes the wait for one frame of the game."
)
## The height of each picture, so the three need a short scroll on a phone.
const PICTURE_HEIGHT := 480

## Milliseconds for each sample drawn in the last run, in order.
var _times: Array[float] = []
var _running := false
## Whether the shader has drawn once on this page, so it is compiled.
var _warmed := false
var _closing := false
## The side of each picture in pixels. A browser test that draws on the processor asks for
## less with creature_size=N, since 720 × 720 takes minutes there.
var _side := CreatureVolume.SIZE.x
var _pictures: Array[TextureRect] = []
var _labels: Array[Label] = []
var _creatures: Array[Dictionary] = []
var _status: Label
var _again: Button


func _init() -> void:
	name = "CreatureSpeedTest"
	# Before the page enters the tree, so the popup reads the full size as it is built.
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	if WebTestHook.requested_creature_size() != WebTestHook.NO_SIZE:
		_side = WebTestHook.requested_creature_size()
	for sample: Dictionary in CreatureVolume.samples():
		_creatures.append(CreatureVolume.from_json(sample))
	var column := FullScreenSheet.build(self, TITLE, "CreatureCloseButton", close)
	var scroll := ScrollContainer.new()
	scroll.name = "SpeedScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	DragScroll.attach(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", FullScreenSheet.SEPARATION)
	scroll.add_child(rows)
	_status = _wrapping_label("Status")
	_status.visible = false
	rows.add_child(_status)
	var note := _wrapping_label("Note")
	note.text = NOTE
	rows.add_child(note)
	for creature: Dictionary in _creatures:
		rows.add_child(_picture(creature["name"]))
		rows.add_child(_time_label())
	_again = Button.new()
	_again.name = "AgainButton"
	_again.text = "Again"
	_again.custom_minimum_size = Vector2(0, FullScreenSheet.ROW_HEIGHT)
	_again.pressed.connect(run)
	rows.add_child(_again)
	FullScreenSheet.fade_in(self)
	run()


## Draws the samples one after the other and times each. Does nothing while a run is on.
func run() -> void:
	if _running:
		return
	_running = true
	_again.disabled = true
	_times.clear()
	for label: Label in _labels:
		label.text = WAITING
	if not CreatureVolume.can_draw():
		_show_cannot_draw()
	else:
		await _draw_all()
	_running = false
	_again.disabled = false
	if _closing:
		queue_free()


## The milliseconds of each sample drawn in the last run, so far.
func times() -> Array[float]:
	return _times.duplicate()


## Whether the renderer could not draw the samples.
func cannot_draw() -> bool:
	return _status.visible


## Closes the page, once a run that is on has ended.
func close() -> void:
	_closing = true
	visible = false
	if not _running:
		queue_free()


func _draw_all() -> void:
	# As the sketch does, one drawing first that is not timed: the renderer compiles the
	# shader on its first use, and that would land in the first time.
	if not _warmed:
		_labels[0].text = WARMING
		# One frame of the open page first: a browser that compiles the shader on the
		# processor stalls for minutes, and the browser test must see the page open.
		await RenderingServer.frame_post_draw
		var warm_up: Texture2D = await CreatureVolume.draw(self, _creatures[0], _side)
		if warm_up == null:
			_labels[0].text = FAILED
			_show_cannot_draw()
			return
		_warmed = true
	for index: int in _creatures.size():
		_labels[index].text = DRAWING
		var started := Time.get_ticks_usec()
		var picture: Texture2D = await CreatureVolume.draw(self, _creatures[index], _side)
		var ms := (Time.get_ticks_usec() - started) / 1000.0
		if picture == null:
			_labels[index].text = FAILED
			_show_cannot_draw()
			return
		_pictures[index].texture = picture
		_times.append(ms)
		_labels[index].text = "%s: %d ms" % [_creatures[index]["name"], roundi(ms)]


func _show_cannot_draw() -> void:
	_status.text = CANNOT_DRAW
	_status.visible = true


func _picture(creature_name: String) -> TextureRect:
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(0, PICTURE_HEIGHT)
	picture.tooltip_text = creature_name
	# The finger that drags the list may start on a picture.
	picture.mouse_filter = Control.MOUSE_FILTER_PASS
	_pictures.append(picture)
	return picture


func _time_label() -> Label:
	var label := _wrapping_label("Time%d" % _labels.size())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_labels.append(label)
	return label


func _wrapping_label(label_name: String) -> Label:
	var label := Label.new()
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
