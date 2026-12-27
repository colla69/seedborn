## Draws the five steps of one path on all four body plans into one sheet: a row per plan,
## a column per step. In place of a path, a list of trait ids split by commas draws each
## trait on its own beside Strong Legs, such as the part trees' traits. Needs a display,
## since the creature is drawn by the shader.
##
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png skimmer 42
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png fan_ears
extends SceneTree

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GameState := preload("res://src/game/game_state.gd")

const CELL := 240
const FIRST_BODY := "strong_legs"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var world_seed := int(args[2]) if args.size() > 2 else 42
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(world_seed, true))
	var looks := _looks_of_path(args[1])
	if looks.is_empty():
		for id: String in args[1].split(","):
			looks.append([FIRST_BODY, id])
	var sheet := Image.create(
		CELL * looks.size(), CELL * CreatureForm.PLANS.size(), false, Image.FORMAT_RGBA8
	)
	sheet.fill(Color("1d2433"))
	var row := 0
	for plan: String in CreatureForm.PLANS:
		for column: int in looks.size():
			var picture: Texture2D = await CreatureVolume.draw(
				root, page.creature_holding(looks[column], plan), CELL
			)
			if picture != null:
				var image := picture.get_image()
				image.convert(Image.FORMAT_RGBA8)
				sheet.blend_rect(
					image,
					Rect2i(Vector2i.ZERO, image.get_size()),
					Vector2i(column * CELL, row * CELL)
				)
		row += 1
	sheet.save_png(out)
	page.free()
	quit()


## What the creature holds at each step of the path, or nothing when there is no such path.
func _looks_of_path(path_id: String) -> Array[Array]:
	var looks: Array[Array] = []
	for step: Dictionary in CreatureSteps.steps():
		for tree: Dictionary in ThreeTrees.trees():
			for path: Dictionary in tree["paths"]:
				if path["id"] != path_id:
					continue
				for entry: Dictionary in path["traits"]:
					if entry["id"] == step["id"]:
						looks.append(step["traits"])
	return looks
