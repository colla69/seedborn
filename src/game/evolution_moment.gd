## The moment the species evolves a trait: over the whole tree screen, on a dark ground,
## the old form turns into the new one in TOTAL_SECONDS. The old form's core grows
## brighter, light covers it while it fades into the new form, and the light fades again
## while the new form settles with a small bounce. The trait's name stands below the
## creature, and "Tap to continue" fades in below that at the end. A tap before the end
## jumps to the new form at rest, a tap after it closes the moment. Back and Escape tap.
##
##   var before: Variant = EvolutionMoment.before_of(game)
##   game.unlock("tusks")
##   EvolutionMoment.play_over(tree_screen, before, game, "tusks").finished.connect(_show_tree)
extends Control

## The player closed the moment. The moment frees itself.
signal finished

const CreatureView := preload("res://src/ui/creature_view.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")

const GLOW_SECONDS := 0.5
const CHANGE_SECONDS := 0.7
const SETTLE_SECONDS := 0.8
const TOTAL_SECONDS := GLOW_SECONDS + CHANGE_SECONDS + SETTLE_SECONDS
const HINT_FADE_SECONDS := 0.3
const HINT_TEXT := "Tap to continue"
const BACKGROUND := Color("0b0d14")
const LIGHT_COLOR := Color("fff6d8")
## How bright the old core grows: a modulate of this on each channel.
const CORE_GLOW := 2.2
## The new form starts this much smaller and bounces up to full size.
const SETTLE_FROM := 0.88
## The widest the creature gets: a phone's width.
const MAX_WIDTH := 720.0
const GAP := 16.0


## A soft disc of light, drawn once. Its alpha and scale move.
class Light:
	extends Control

	const RINGS := 12

	func _draw() -> void:
		var radius := minf(size.x, size.y) / 2.0
		for ring: int in RINGS:
			var share := 1.0 - float(ring) / RINGS
			draw_circle(size / 2.0, radius * share, Color(LIGHT_COLOR, 1.0 / RINGS * 2.0))


var before_form: RefCounted
var after_form: RefCounted
## On the three trees, the creatures of play_creatures() in place of the forms.
var before_creature: Dictionary = {}
var after_creature: Dictionary = {}

var _stage := Control.new()
var _old := CreatureView.new()
var _new := CreatureView.new()
var _light := Light.new()
var _name := Label.new()
var _hint := Label.new()
var _tween: Tween
var _at_rest := false


func _init() -> void:
	name = "EvolutionMoment"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for view: Control in [_old, _new, _light]:
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(view)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.name = "Stage"
	_old.name = "OldForm"
	_new.name = "NewForm"
	_light.name = "Light"
	_name.name = "TraitName"
	_name.theme_type_variation = &"TitleLabel"
	_hint.name = "Hint"
	_hint.theme_type_variation = &"SmallLabel"
	_hint.text = HINT_TEXT
	for label: Label in [_name, _hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	add_child(_stage)
	resized.connect(_lay_out)


## What the moment of game turns from, read before its species takes the trait: the form
## of the old tree, or the new creature of the group in biome on the three trees.
static func before_of(game: RefCounted, biome: String = "") -> Variant:
	if GroupCreature.is_new(game):
		return GroupCreature.of(game, _biome_or_shown(game, biome))
	return CreatureForm.of_game(game)


## Adds a moment above everything else on screen and plays it: from before, as before_of()
## read it with the same biome, to game's species now, with the trait's name.
static func play_over(
	screen: Node, before: Variant, game: RefCounted, trait_id: String, biome: String = ""
) -> Control:
	var moment := new()
	screen.add_child(moment)
	if GroupCreature.is_new(game):
		var after := GroupCreature.of(game, _biome_or_shown(game, biome))
		moment.play_creatures(before, after, game.three.name_of(trait_id))
	else:
		var entry: Dictionary = game.tree_index.entry(game.tree, trait_id)
		moment.play(before, CreatureForm.of_game(game), entry["name"])
	return moment


static func _biome_or_shown(game: RefCounted, biome: String) -> String:
	return biome if biome != "" else GroupCreature.shown_biome(game)


## Starts the moment from the form before the trait to the form after it.
func play(before: RefCounted, after: RefCounted, trait_name: String) -> void:
	before_form = before
	after_form = after
	_old.show_form(before)
	_new.show_form(after)
	_name.text = trait_name
	_start()


## The moment of a game on the three trees, from the creature before the trait to the one
## after it, as GroupCreature.of() builds them. Both pictures are drawn before the moment
## starts, so it does not stutter.
func play_creatures(before: Dictionary, after: Dictionary, trait_name: String) -> void:
	before_creature = before
	after_creature = after
	_name.text = trait_name
	_old.modulate.a = 0.0
	_new.modulate.a = 0.0
	_hint.modulate.a = 0.0
	await _old.show_creature(before)
	await _new.show_creature(after)
	if not _at_rest:
		_start()


## Whether the moment has started to move, once its pictures are drawn.
func has_started() -> bool:
	return _tween != null


func _start() -> void:
	_old.modulate.a = 1.0
	_new.modulate.a = 0.0
	_light.modulate.a = 0.0
	_hint.modulate.a = 0.0
	_new.scale = Vector2.ONE * SETTLE_FROM
	_old.core_light = 1.0
	_lay_out()
	_tween = create_tween()
	_tween.tween_property(_old, "core_light", CORE_GLOW, GLOW_SECONDS)
	var half := CHANGE_SECONDS / 2.0
	_tween.tween_property(_light, "modulate:a", 1.0, half)
	_tween.tween_property(_old, "modulate:a", 0.0, half)
	_tween.parallel().tween_property(_new, "modulate:a", 1.0, half)
	_tween.tween_property(_light, "modulate:a", 0.0, SETTLE_SECONDS)
	(
		_tween
		. parallel()
		. tween_property(_new, "scale", Vector2.ONE, SETTLE_SECONDS)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.tween_property(_hint, "modulate:a", 1.0, HINT_FADE_SECONDS)
	_tween.tween_callback(_rest)


## Whether the new form stands at rest and the hint shows: the next tap closes the moment.
func is_at_rest() -> bool:
	return _at_rest


## Jumps to the new form at rest, or closes the moment once it is there.
func tap() -> void:
	if not _at_rest:
		_rest()
		return
	finished.emit()
	queue_free()


func _rest() -> void:
	if _tween != null:
		_tween.kill()
	_old.core_light = 1.0
	_old.modulate.a = 0.0
	_new.modulate.a = 1.0
	_new.scale = Vector2.ONE
	_light.modulate.a = 0.0
	_hint.modulate.a = 1.0
	_at_rest = true


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tap()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		tap()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		tap()


## Opaque, so the tree under the moment does not show through.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)


## The creature as wide as the screen, up to MAX_WIDTH, square, with the name and the hint
## below it, the three together in the middle of the screen.
func _lay_out() -> void:
	var width := minf(size.x, MAX_WIDTH)
	for label: Label in [_name, _hint]:
		label.size.x = width
		label.size.y = label.get_minimum_size().y
	var side := minf(width, size.y - _name.size.y - _hint.size.y - 2.0 * GAP)
	side = maxf(side, 0.0)
	var height := side + GAP + _name.size.y + GAP + _hint.size.y
	var top := (size.y - height) / 2.0
	_stage.position = Vector2((size.x - side) / 2.0, top)
	_stage.size = Vector2(side, side)
	for view: Control in [_old, _new, _light]:
		view.pivot_offset = _stage.size / 2.0
	var left := (size.x - width) / 2.0
	_name.position = Vector2(left, top + side + GAP)
	_hint.position = Vector2(left, _name.position.y + _name.size.y + GAP)
