extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const ReachButton := preload("res://src/ui/reach_button.gd")


func test_wide_content_is_a_problem_unless_the_scroll_pans_both_ways() -> void:
	for pans: bool in [false, true]:
		var viewport := _phone_with_wide_scroll(pans)
		await Phone.lay_out()
		var found := Phone.problems(viewport)
		if pans:
			assert_eq(found, [] as Array[String], "a map that pans both ways may be wide")
		else:
			assert_true(found.any(func(line: String) -> bool: return line.contains("sideways")))
		viewport.free()


func test_a_compact_screen_allows_lower_buttons_but_not_too_low() -> void:
	var cases: Array[Array] = [
		# compact, a ReachButton, height, a problem
		[true, false, 72.0, false],
		[true, true, 64.0, false],
		[true, false, 64.0, true],
		[true, true, 60.0, true],
		[true, false, 60.0, true],
		[false, false, 72.0, true],
		[false, true, 72.0, true],
		[false, false, 88.0, false],
	]
	for case: Array in cases:
		var viewport := _phone_with_button(case[0], case[1], case[2])
		await Phone.lay_out()
		var found := Phone.problems(viewport)
		assert_eq(not found.is_empty(), case[3], "%s: %s" % [case, found])
		viewport.free()


func _phone_with_button(compact: bool, reaches: bool, height: float) -> SubViewport:
	var screen := Control.new()
	screen.size = Vector2(Phone.SIZE)
	screen.set_meta(Phone.COMPACT_META, compact)
	var button: Button = ReachButton.new() if reaches else Button.new()
	button.text = "Eyes 3"
	button.position = Vector2(100, 100)
	button.size = Vector2(200, height)
	screen.add_child(button)
	var viewport := SubViewport.new()
	viewport.size = Phone.SIZE
	viewport.add_child(screen)
	(Engine.get_main_loop() as SceneTree).root.add_child(viewport)
	return viewport


func _phone_with_wide_scroll(pans: bool) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Phone.SIZE
	var screen := Control.new()
	screen.size = Vector2(Phone.SIZE)
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(600, 600)
	scroll.set_meta(Phone.PAN_META, pans)
	var content := Control.new()
	content.custom_minimum_size = Vector2(2000, 2000)
	scroll.add_child(content)
	screen.add_child(scroll)
	viewport.add_child(screen)
	(Engine.get_main_loop() as SceneTree).root.add_child(viewport)
	return viewport
