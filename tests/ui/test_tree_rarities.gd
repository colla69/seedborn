## The rarity marks on the tree screen at 720×1280 (issue #198). Kept apart from
## test_phone_screens.gd, which is at the lint's file length cap.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitMarks := preload("res://src/game/trait_marks.gd")

const SEEDS := 6


## The tree marks its rarities in the top left corner of the node, apart from the ground
## mark, and the sheet of a rarity says "Rare".
func test_the_tree_screen_marks_rarities_on_a_phone() -> void:
	var marked := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var canvas: Control = screen.get_node("%Canvas")
		var rare_id := ""
		for entry: Dictionary in game.tree:
			var button: Button = canvas.get_node(NodePath(entry["id"]))
			var is_rare: bool = entry.get(SkillTree.RARE, false)
			assert_eq(button.get_node("Rare").visible, is_rare, entry["id"])
			if is_rare:
				rare_id = entry["id"]
		if rare_id != "":
			marked += 1
			var corner := TraitMarks.RARE_RADIUS * 2.8
			var ground_left := TreeScreen.NODE_SIZE.x - TraitMarks.GROUND_RADIUS * 2.6
			assert_true(corner < ground_left, "the rarity and ground marks overlap")
			assert_true(corner < TreeScreen.NODE_SIZE.y, "the rarity mark leaves the node")
			await _open_sheet(screen, rare_id)
			var card: Control = screen.get_node("%SheetColumn")
			assert_true(card.is_shimmering(), "%s: the frame shimmers" % rare_id)
			assert_true(not card.all_text().contains("Rare"), "%s: no Rare line" % rare_id)
			var found := Phone.problems(phone)
			assert_true(found.is_empty(), "%s: %s" % [rare_id, "; ".join(found.slice(0, 3))])
		phone.free()
	assert_true(marked > 0, "no game of %d seeds has a rarity" % SEEDS)


func _open_sheet(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()
	await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	await Phone.lay_out()
