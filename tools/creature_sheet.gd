## Draws the five steps of one path on all four body plans into one sheet: a row per plan,
## a column per step. Needs a display, since the creature is drawn by the shader.
##
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png skimmer 42
extends SceneTree

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GameState := preload("res://src/game/game_state.gd")

const CELL := 240


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var path_id: String = args[1]
	var world_seed := int(args[2]) if args.size() > 2 else 42
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(world_seed, true))
	var all := CreatureSteps.steps()
	var indices: Array[int] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			if path["id"] != path_id:
				continue
			for entry: Dictionary in path["traits"]:
				for i: int in all.size():
					if all[i]["id"] == entry["id"]:
						indices.append(i)
	var sheet := Image.create(
		CELL * indices.size(), CELL * CreatureForm.PLANS.size(), false, Image.FORMAT_RGBA8
	)
	sheet.fill(Color("1d2433"))
	var row := 0
	for plan: String in CreatureForm.PLANS:
		for column: int in indices.size():
			var picture: Texture2D = await CreatureVolume.draw(
				root, page.creature_of(indices[column], plan), CELL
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
