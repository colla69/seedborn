extends "res://tests/test_case.gd"

const GlobePreviewScene := preload("res://src/render/globe_preview.tscn")
const GameState := preload("res://src/game/game_state.gd")

## A phone held upright, and a desktop browser window.
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(1280, 720)]
## The radius of the globe's sphere mesh in planet_globe.tscn.
const GLOBE_RADIUS := 1.0


func test_the_globe_is_whole_in_a_tall_and_a_wide_window() -> void:
	for size: Vector2i in WINDOW_SIZES:
		for with_seed_controls: bool in [true, false]:
			var window := _open(size, with_seed_controls)
			await _lay_out()
			var label := "%s, seed controls %s" % [size, with_seed_controls]
			var globe_viewport: SubViewport = window.get_node("GlobePreview").get_node(
				"%GlobeView/Viewport"
			)
			var view := Rect2(Vector2.ZERO, Vector2(globe_viewport.size))
			assert_true(view.size.y > 0.0, "%s: the globe view has a height" % label)
			for edge: Vector2 in _globe_edges(window):
				assert_true(view.has_point(edge), "%s: globe edge %s in %s" % [label, edge, view])
			window.free()


## The globe shows whole without scrolling; the seed controls below it may need a scroll
## down, but none reaches past the window's sides.
func test_the_globe_screen_stays_inside_a_wide_window() -> void:
	var window := _open(Vector2i(1280, 720), true)
	await _lay_out()
	var area := Rect2(Vector2.ZERO, Vector2(window.size)).grow(1.0)
	var screen: Control = window.get_node("GlobePreview")
	for name: String in ["BackButton", "Title", "GlobeView", "Scroll"]:
		var control: Control = screen.get_node("%" + name)
		assert_true(
			area.encloses(control.get_global_rect()), "%s: %s" % [name, control.get_global_rect()]
		)
	for name: String in ["SeedRow", "NewSeedButton", "MildToggle"]:
		var rect := (screen.get_node("%" + name) as Control).get_global_rect()
		assert_true(
			rect.position.x >= area.position.x and rect.end.x <= area.end.x, "%s: %s" % [name, rect]
		)
	window.free()


func _open(size: Vector2i, with_seed_controls: bool) -> SubViewport:
	var window := SubViewport.new()
	window.size = size
	var screen: Control = GlobePreviewScene.instantiate()
	if with_seed_controls:
		screen.start_with(42, false)
	else:
		screen.show_game(GameState.new_game(42, true))
	window.add_child(screen)
	(Engine.get_main_loop() as SceneTree).root.add_child(window)
	return window


func _lay_out() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for frame: int in 3:
		await tree.process_frame


## Where the top, bottom, left and right of the globe's outline fall in its view. The outline
## of a sphere seen in perspective lies where the sight lines touch it, a little wider than
## its middle circle.
func _globe_edges(window: SubViewport) -> Array[Vector2]:
	var camera: Camera3D = window.get_node("GlobePreview").get_node("%PlanetGlobe/Camera")
	var center: Vector3 = (
		window.get_node("GlobePreview").get_node("%PlanetGlobe/Globe").global_position
	)
	var eye := camera.global_position
	var distance := eye.distance_to(center)
	var forward := (center - eye) / distance
	var touch_angle := asin(GLOBE_RADIUS / distance)
	var reach := sqrt(distance * distance - GLOBE_RADIUS * GLOBE_RADIUS)
	var edges: Array[Vector2] = []
	var basis := camera.global_basis
	for side: Vector3 in [basis.y, -basis.y, -basis.x, basis.x]:
		var sight := forward * cos(touch_angle) + side * sin(touch_angle)
		edges.append(camera.unproject_position(eye + sight * reach))
	return edges
