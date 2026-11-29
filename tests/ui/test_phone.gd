extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")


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
