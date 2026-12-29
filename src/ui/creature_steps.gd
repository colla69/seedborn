## The Debug page for looking through the new creature: choose a tree, a part and a trait,
## listed as "Body · Front limbs: Strong Legs", and a body plan, and the page draws the
## creature of the game's seed with that trait, and under the picture the milliseconds from
## the start of the drawing until its pixels could be read back. A trait shows with the
## traits on its shortest way, an answer of level 2 with its level 1.
##
##   var page := CreatureSteps.new()
##   page.start_with(game)
##   debug_screen.add_child(page)
extends Control

const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const WebTestHook := preload("res://src/ui/web_test_hook.gd")

const TITLE := "Creature steps"
const CANNOT_DRAW := (
	"This renderer cannot draw the new creatures." + " The rest of the game works as before."
)
const DRAWING := "drawing…"
const FAILED := "not drawn"
const WARMING := "preparing the shader…"
## The first Body trait: without it the creature is still the drop.
const FIRST_BODY := "strong_legs"
## The window of the first drawing, twice as high as wide, from above the square to below it.
const TALL_WINDOW := Rect2(0.2, -0.1, 0.6, 1.2)

## Draws a creature into a picture; a test can count the draws.
var drawer: Callable = CreatureVolume.draw
## The drawn plan → the milliseconds of its last drawing, for a browser test.
var _times: Dictionary = {}
var _running := false
## Whether the shader has drawn once on this page, so it is compiled.
var _warmed := false
## The pixels of the first drawing, of TALL_WINDOW, for a browser test.
var _tall_size := Vector2.ZERO
var _closing := false
## The side of the picture in pixels. A browser test that draws on the processor asks for
## less with creature_size=N, since 720 × 720 takes seconds there.
var _side := CreatureVolume.SIZE.x
var _steps: Array[Dictionary] = []
var _seed_look: Dictionary = {}
var _paint: Dictionary = {}
var _step := 0
## Trait ids still to draw after the current one, and the ids drawn so far.
var _queue: Array[String] = []
var _drawn_ids: Array[String] = []
var _plan: String = CreatureForm.PLANS[0]
var _choice: OptionButton
var _plan_buttons: Dictionary = {}
var _picture: TextureRect
var _time: Label
var _status: Label


func _init() -> void:
	name = "CreatureSteps"
	# Before the page enters the tree, so the popup reads the full size as it is built.
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Call before the page enters the tree: the creature takes the seed's plan and proportions,
## the skin of game's planet and the land of the group a species screen shows.
func start_with(game: RefCounted) -> void:
	var seed_form: RefCounted = CreatureForm.of(game.world_seed)
	_plan = seed_form.plan
	_seed_look = {
		"thickness": seed_form.thickness, "length": seed_form.length, "eyes": seed_form.eyes
	}
	_paint = CreatureBuild.colours(game.planet, _biome_of(game))
	_steps = steps()


## Every trait of the part trees by tree and part, then every answer: {"id", "name"}, and
## for an answer "traits", all the creature holds to show it. A trait of the part trees
## shows with its shortest way on the plan, by way_of().
static func steps() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for tree_id: String in PartTraits.trees():
		for part: String in PartTraits.parts_of(tree_id):
			for id: String in PartTraits.ids_on_part(part):
				var trait_name: String = PartTraits.trait_by_id(id)["name"]
				var label := (
					"%s · %s: %s"
					% [PartTraits.TREE_NAMES[tree_id], PartTraits.part_name(part), trait_name]
				)
				found.append({"id": id, "name": label})
	for entry: Dictionary in ThreeTrees.answers():
		var level := int(entry["level"])
		var held: Array[String] = [FIRST_BODY]
		if level > 1:
			held.append(ThreeTrees.answer(entry["danger"], entry["tree"], 1)["id"])
		held.append(entry["id"])
		var danger := String(entry["danger"]).capitalize()
		var label := "%s answer %d: %s" % [danger, level, entry["name"]]
		found.append({"id": entry["id"], "name": label, "traits": held})
	return found


## The creature the page draws for the step at index on plan: an answer with what it
## holds, a trait of the part trees grown by its shortest way, with the limbs it grew.
func creature_of(index: int, plan: String) -> Dictionary:
	var step: Dictionary = _steps[index]
	if step.has("traits"):
		return creature_holding(step["traits"], plan)
	var growth := way_of(step["id"], plan)
	var look := _seed_look.duplicate()
	look["plan"] = plan
	look["traits"] = growth.held()
	look[CreatureBuild.LIMBS] = growth.limbs()
	return CreatureBuild.build(look, _paint)


## The part trees of an animal of plan that grew the shortest way to trait_id, by
## PartGrowth.way_to_trait(), with every planet need met: the page draws each trait, also
## one the planet of the game does not grow. Without a way it grows nothing.
static func way_of(trait_id: String, plan: String) -> PartGrowth:
	var growth := PartGrowth.new(plan, {})
	growth.meet_every_planet_need()
	for id: String in growth.way_to_trait(trait_id):
		growth.take(id, 0)
	return growth


## The creature of this game's seed and planet that holds traits, on plan.
func creature_holding(traits: Array, plan: String) -> Dictionary:
	var look := _seed_look.duplicate()
	look["plan"] = plan
	look["traits"] = traits
	return CreatureBuild.build(look, _paint)


## The seed's creature on plan with the limbs front and back, each "" for none.
func creature_with_limbs(plan: String, front: String, back: String) -> Dictionary:
	var look := _seed_look.duplicate()
	look["plan"] = plan
	look["traits"] = []
	look["limbs"] = {"front": front, "back": back}
	return CreatureBuild.build(look, _paint)


## Shows the step at index on plan. A choice made during a drawing shows once it ends.
func choose(index: int, plan: String) -> void:
	_step = index
	_plan = plan
	_choice.select(index)
	for each: String in _plan_buttons:
		(_plan_buttons[each] as Button).set_pressed_no_signal(each == plan)
	_redraw()


## The drawn plan → the milliseconds of its last drawing.
func times() -> Dictionary:
	return _times.duplicate()


## The width and height of the first drawing, of TALL_WINDOW, as [width, height], or [0, 0].
func tall_size() -> Array[float]:
	return [_tall_size.x, _tall_size.y]


## Draws the steps of these trait ids one after another, after the current drawing.
func queue_steps(ids: Array[String]) -> void:
	_queue = ids.duplicate()


## The trait ids of the steps drawn so far, in order.
func drawn_steps() -> Array[String]:
	return _drawn_ids.duplicate()


## Whether the renderer could not draw the creature.
func cannot_draw() -> bool:
	return _status.visible


## Closes the page, once a drawing that is on has ended.
func close() -> void:
	_closing = true
	visible = false
	if not _running:
		queue_free()


func _ready() -> void:
	if WebTestHook.requested_creature_size() != WebTestHook.NO_SIZE:
		_side = WebTestHook.requested_creature_size()
	var column := FullScreenSheet.build(self, TITLE, "CreatureCloseButton", close)
	var scroll := ScrollContainer.new()
	scroll.name = "StepsScroll"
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
	rows.add_child(_trait_choice())
	rows.add_child(_plan_row())
	_picture = TextureRect.new()
	_picture.name = "Picture"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The finger that drags the list may start on the picture.
	_picture.mouse_filter = Control.MOUSE_FILTER_PASS
	rows.add_child(_picture)
	_time = _wrapping_label("Time")
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_time)
	resized.connect(_fit_picture)
	FullScreenSheet.fade_in(self)
	if _queue.is_empty():
		queue_steps(WebTestHook.requested_creature_steps())
	choose(0, _plan)


func _trait_choice() -> OptionButton:
	_choice = OptionButton.new()
	_choice.name = "TraitChoice"
	_choice.custom_minimum_size = Vector2(0, FullScreenSheet.ROW_HEIGHT)
	_choice.fit_to_longest_item = false
	_choice.clip_text = true
	for step: Dictionary in _steps:
		_choice.add_item(step["name"])
	_choice.item_selected.connect(func(index: int) -> void: choose(index, _plan))
	return _choice


func _plan_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Plans"
	var group := ButtonGroup.new()
	for plan: String in CreatureForm.PLANS:
		var button := Button.new()
		button.name = plan.capitalize() + "Button"
		button.text = plan.capitalize()
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, FullScreenSheet.ROW_HEIGHT)
		button.pressed.connect(func() -> void: choose(_step, plan))
		_plan_buttons[plan] = button
		row.add_child(button)
	return row


## The picture is square and as wide as the page.
func _fit_picture() -> void:
	_picture.custom_minimum_size = Vector2(0, _picture.size.x)


## Draws the chosen step until the drawing matches the latest choice. Does nothing while a
## drawing is on: that drawing looks at the choice again when it ends.
func _redraw() -> void:
	if _running:
		return
	_running = true
	await _draw_chosen()
	_running = false
	if _closing:
		queue_free()


func _draw_chosen() -> void:
	# A drawing first that is not timed: the renderer compiles the shader on its first use,
	# and that would land in the first time.
	# It shows a tall window, so a browser test sees the shader draw outside the square too.
	if not _warmed:
		_time.text = WARMING
		var tall := creature_of(_step, _plan)
		tall["window"] = TALL_WINDOW
		var warm_up: Texture2D = await drawer.call(self, tall, _side)
		if warm_up == null:
			_time.text = FAILED
			_show_cannot_draw()
			return
		_warmed = true
		_tall_size = warm_up.get_size()
	var drawn := [-1, ""]
	while drawn != [_step, _plan] and not _closing:
		drawn = [_step, _plan]
		_time.text = DRAWING
		var started := Time.get_ticks_usec()
		var picture: Texture2D = await drawer.call(self, creature_of(_step, _plan), _side)
		var ms := (Time.get_ticks_usec() - started) / 1000.0
		if picture == null:
			_time.text = FAILED
			_show_cannot_draw()
			return
		_picture.texture = picture
		_times[drawn[1]] = ms
		_time.text = "%s on %s: %d ms" % [_steps[drawn[0]]["name"], drawn[1], roundi(ms)]
		_drawn_ids.append(_steps[drawn[0]]["id"])
		_take_from_queue()


## Makes the next known id of the queue the chosen step.
func _take_from_queue() -> void:
	while not _queue.is_empty():
		var index := index_of(_queue.pop_front())
		if index >= 0:
			_step = index
			_choice.select(index)
			return


## The index of the step of the trait id, or -1.
func index_of(id: String) -> int:
	for index: int in _steps.size():
		if _steps[index]["id"] == id:
			return index
	return -1


func _show_cannot_draw() -> void:
	_status.text = CANNOT_DRAW
	_status.visible = true


func _wrapping_label(label_name: String) -> Label:
	var label := Label.new()
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## The land of the group a species screen shows.
static func _biome_of(game: RefCounted) -> String:
	return GroupCreature.shown_biome(game)
