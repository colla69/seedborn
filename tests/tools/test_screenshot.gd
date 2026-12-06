extends "res://tests/test_case.gd"

const Screenshot := preload("res://tools/screenshot.gd")
const Phone := preload("res://tests/ui/phone.gd")
const MainScene := preload("res://src/main.tscn")


## Back swaps the debug screen for the map and frees it, so the next step must find its
## button on the map, not on the freed screen.
func test_a_step_after_a_screen_swap_runs_on_the_new_screen() -> void:
	var phone := Phone.open(MainScene, func(screen: Control) -> void: screen.start_with(42, true))
	await Phone.lay_out()
	var problem: String = await Screenshot.run_steps(phone, ["press=BackButton", "wait=0"])
	assert_eq(problem, "")
	assert_true(Phone.screen_of(phone).find_child("LegendButton", true, false) != null)
	phone.free()
