## Draws the last step of one path on all four body plans, turned as the full view can
## turn them: a row per plan, a column per side (first view, front, back, other side, above,
## below). For a look at parts that are cut or open from some side. Needs a display.
##
##   ./scripts/godot.sh --path . --script res://tools/creature_turns.gd -- out.png skimmer 42
extends SceneTree

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureFullView := preload("res://src/ui/creature_full_view.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GameState := preload("res://src/game/game_state.gd")

const CELL := 240
## Where the camera looks from, in the creature's space: its head points to +x.
const SIDES: Array[Vector3] = [
	Vector3.ZERO,
	Vector3(1, 0.05, 0),
	Vector3(-1, 0.05, 0),
	Vector3(-0.3, 0.1, -1),
	Vector3.UP,
	Vector3.DOWN
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var path_id: String = args[1]
	var world_seed := int(args[2]) if args.size() > 2 else 42
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(world_seed, true))
	var step := _last_step(path_id)
	var sheet := Image.create(
		CELL * SIDES.size(), CELL * CreatureForm.PLANS.size(), false, Image.FORMAT_RGBA8
	)
	sheet.fill(Color("1d2433"))
	var row := 0
	for plan: String in CreatureForm.PLANS:
		for column: int in SIDES.size():
			var creature: Dictionary = page.creature_of(step, plan)
			creature["turn"] = _turn_towards(SIDES[column])
			var picture: Texture2D = await CreatureVolume.draw(root, creature, CELL)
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


## The index in CreatureSteps.steps() of the last trait of the path.
func _last_step(path_id: String) -> int:
	var all := CreatureSteps.steps()
	var found := 0
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			if path["id"] != path_id:
				continue
			for entry: Dictionary in path["traits"]:
				for i: int in all.size():
					if all[i]["id"] == entry["id"]:
						found = i
	return found


## The turn that moves the first view's camera to look from side, upright where it can, and
## from above or below with the head at the top; zero is the first view.
func _turn_towards(side: Vector3) -> Basis:
	if side == Vector3.ZERO:
		return Basis.IDENTITY
	return (
		_camera(side.normalized()) * _camera(CreatureFullView.TOWARDS_VIEWER.normalized()).inverse()
	)


## The axes of a camera that looks from towards: to the right, up and towards the viewer.
func _camera(towards: Vector3) -> Basis:
	var up := Vector3.UP if absf(towards.y) < 0.99 else Vector3.RIGHT
	var across := up.cross(towards).normalized()
	return Basis(across, towards.cross(across), towards)
