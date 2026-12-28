## Draws the five steps of one path on all four body plans into one sheet: a row per plan,
## a column per step. In place of a path, a list of trait ids split by commas draws each
## trait on its own beside Strong Legs, such as the part trees' traits; a + joins traits
## held together in one column. Prints how long the drawings took. Needs a display, since
## the creature is drawn by the shader.
##
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png skimmer 42
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png fan_ears
##   ./scripts/godot.sh --path . --script res://tools/creature_sheet.gd -- out.png gills+fat_tail
##
## With the path "limbs" instead, a column is one new limb of the part trees at one of its
## places, with Strong Legs at the other end; "older_limbs" does the same for the limbs of the
## old trees. With "gut" or "energy", a column is one new gut
## or energy of the part trees, after Strong Legs.
extends SceneTree

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const GameState := preload("res://src/game/game_state.gd")
const VolumeGuts := preload("res://src/render/volume_guts.gd")
const VolumeEnergies := preload("res://src/render/volume_energies.gd")

const CELL := 240
const FIRST_BODY := "strong_legs"
const NEW_LIMBS: Array[String] = [
	"stubby_legs",
	"wide_paddles",
	"thick_legs",
	"jumping_legs",
	"root_feet",
	"climbing_hooks",
	"gliding_folds",
]
## The limbs of the old trees, drawn at their end too.
const OLDER_LIMBS: Array[String] = [
	"thin_legs",
	"digging_claws",
	"belly_slide",
	"stilt_legs",
	"skate_fins",
	"shard_feet",
	"branch_arms",
	"clinging_roots",
	"low_legs",
	"oil_feet",
	"sea_strider",
	"slag_fins",
	"crust_feet",
	"tunnel_builder",
	"ice_hooks",
	"snow_paddles",
]
const LIMB_SHEETS := {"limbs": NEW_LIMBS, "older_limbs": OLDER_LIMBS}
const NEW_PARTS := {"gut": VolumeGuts.TRAITS, "energy": VolumeEnergies.TRAITS}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var path_id: String = args[1]
	var world_seed := int(args[2]) if args.size() > 2 else 42
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(world_seed, true))
	if NEW_PARTS.has(path_id):
		path_id = ",".join(PackedStringArray(NEW_PARTS[path_id]))
	var columns: Array[Callable] = (
		_limb_columns(page, LIMB_SHEETS[path_id])
		if LIMB_SHEETS.has(path_id)
		else _step_columns(page, path_id)
	)
	if columns.is_empty():
		columns = _trait_columns(page, path_id)
	var sheet := Image.create(
		CELL * columns.size(), CELL * CreatureForm.PLANS.size(), false, Image.FORMAT_RGBA8
	)
	sheet.fill(Color("1d2433"))
	var row := 0
	var started := Time.get_ticks_usec()
	for plan: String in CreatureForm.PLANS:
		for column: int in columns.size():
			var creature: Dictionary = columns[column].call(plan)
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
	var count := columns.size() * CreatureForm.PLANS.size()
	var took := (Time.get_ticks_usec() - started) / 1000.0
	print("%d drawings in %.0f ms, %.1f ms each" % [count, took, took / maxi(count, 1)])
	sheet.save_png(out)
	page.free()
	quit()


## A column per step of the path: each builds the creature of that step on a plan.
func _step_columns(page: CreatureSteps, path_id: String) -> Array[Callable]:
	var all := CreatureSteps.steps()
	var columns: Array[Callable] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			if path["id"] != path_id:
				continue
			for entry: Dictionary in path["traits"]:
				for i: int in all.size():
					if all[i]["id"] == entry["id"]:
						var index := i
						columns.append(
							func(plan: String) -> Dictionary: return page.creature_of(index, plan)
						)
	return columns


## A column per entry of a comma list of trait ids, each beside Strong Legs; a + joins
## traits held together.
func _trait_columns(page: CreatureSteps, list: String) -> Array[Callable]:
	var columns: Array[Callable] = []
	for entry: String in list.split(","):
		var held: Array = [FIRST_BODY]
		held.append_array(entry.split("+"))
		columns.append(func(plan: String) -> Dictionary: return page.creature_holding(held, plan))
	return columns


## A column per limb of ids and place, with Strong Legs at the other end.
func _limb_columns(page: CreatureSteps, ids: Array[String]) -> Array[Callable]:
	var columns: Array[Callable] = []
	for id: String in ids:
		for place: String in PartTraits.trait_by_id(id)["parts"]:
			var front := id if place == "front" else FIRST_BODY
			var back := id if place == "back" else FIRST_BODY
			columns.append(
				func(plan: String) -> Dictionary: return page.creature_with_limbs(plan, front, back)
			)
	return columns
