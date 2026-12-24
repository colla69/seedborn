## The screenshot screen "creature": the Debug page with the new creature of the game's
## seed, one trait on one body plan at a time. press= works on its buttons, such as
## press=StarButton.
##
##   ./scripts/screenshot.sh build/shots/creature.png creature 42 press=StarButton
extends VBoxContainer

const CreatureSteps := preload("res://src/ui/creature_steps.gd")

var _game: RefCounted


func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	var page := CreatureSteps.new()
	page.start_with(_game)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(page)
