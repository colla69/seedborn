## Draws the five steps of one path on all four body plans into one sheet: a row per plan,
## a column per step. In place of a path it takes "gut" or "energy" and draws each gut or
## energy of the part trees after Strong Legs. Prints how long the drawings took. Needs a
## display, since the creature is drawn by the shader.
##
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png skimmer 42
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png gut 42
extends SceneTree

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GameState := preload("res://src/game/game_state.gd")
const VolumeGuts := preload("res://src/render/volume_guts.gd")
const VolumeEnergies := preload("res://src/render/volume_energies.gd")

const CELL := 240
const PART_TRAITS := {"gut": VolumeGuts.TRAITS, "energy": VolumeEnergies.TRAITS}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var path_id: String = args[1]
	var world_seed := int(args[2]) if args.size() > 2 else 42
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(world_seed, true))
	var looks := _looks(path_id)
	var sheet := Image.create(
		CELL * looks.size(), CELL * CreatureForm.PLANS.size(), false, Image.FORMAT_RGBA8
	)
	sheet.fill(Color("1d2433"))
	var row := 0
	var started := Time.get_ticks_usec()
	for plan: String in CreatureForm.PLANS:
		for column: int in looks.size():
			var picture: Texture2D = await CreatureVolume.draw(
				root, page.creature_with(looks[column], plan), CELL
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
	var count := looks.size() * CreatureForm.PLANS.size()
	var took := (Time.get_ticks_usec() - started) / 1000.0
	print("%d drawings in %.0f ms, %.1f ms each" % [count, took, took / count])
	sheet.save_png(out)
	page.free()
	quit()


## The traits each column holds: the steps of the path, or a gut or an energy each.
func _looks(path_id: String) -> Array[Array]:
	var looks: Array[Array] = []
	if PART_TRAITS.has(path_id):
		for id: String in PART_TRAITS[path_id]:
			looks.append([CreatureSteps.FIRST_BODY, id])
		return looks
	for step: Dictionary in CreatureSteps.steps():
		if _path_of(step["id"]) == path_id:
			looks.append(step["traits"])
	return looks


static func _path_of(trait_id: String) -> String:
	var found := ThreeTrees.trait_by_id(trait_id)
	return found.get("path", "")
