## The screenshot screen "creature": the creature of the game's seed in every step of the
## work so far, from the top: its drop, then the bare body of each plan.
##
##   ./scripts/screenshot.sh build/shots/creature.png creature 42
extends VBoxContainer

const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")

var _game: RefCounted


func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	var form := CreatureForm.of(_game.world_seed, _game.planet, [])
	var steps: Array[RefCounted] = [form]
	for plan: String in CreatureForm.PLANS:
		steps.append(form.on_plan(plan, false))
	for step: RefCounted in steps:
		var view := CreatureView.new()
		view.name = "Creature" + (" drop" if step.is_drop else " " + step.plan).capitalize()
		view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_child(view)
		view.show_form(step)
