## The rows of part buttons on the part-tree screen: four parts stand two by two, any
## other count three in a row.
extends "res://tests/test_case.gd"

const Scene := preload("res://src/game/part_tree_screen.tscn")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const GameState := preload("res://src/game/game_state.gd")

const SEED := 42


func test_four_parts_stand_two_in_a_row_and_other_counts_three() -> void:
	assert_eq(PartTreeRules.parts_per_row(4), 2, "four: two in a row")
	assert_eq(PartTreeRules.parts_per_row(3), 3, "three: one row")
	assert_eq(PartTreeRules.parts_per_row(5), 3, "five: three and two")


## No tab has four parts yet, but Metabolism will (#713): its buttons must stand two by two.
func test_the_screen_shows_four_parts_in_two_rows_of_two() -> void:
	var screen: Control = Scene.instantiate()
	screen.start_with(GameState.new_game(SEED, true))
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var parts: Array[String] = []
	parts.assign(
		PartTraits.parts_of("body").slice(0, 3) + PartTraits.parts_of("senses").slice(0, 1)
	)
	screen.call("_build_parts", parts)
	var rows: Array[int] = []
	for row: Node in (screen.get("_parts") as Node).get_children():
		rows.append(row.get_child_count())
	assert_eq(rows, [2, 2] as Array[int], "two rows of two")
	screen.free()
