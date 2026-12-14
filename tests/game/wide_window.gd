## Opens a screen in a window wide enough for a tree of five tiers beside the seed of life
## in a column of its own. The headless test window is 1280 px wide, too narrow for that.
## Freeing the screen frees the window too. Input from the test window does not reach it.
##
##   var screen := WideWindow.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
##   screen.free()
extends RefCounted

const SIZE := Vector2i(2000, 1280)


static func open(scene: PackedScene, setup: Callable) -> Control:
	var window := SubViewport.new()
	window.size = SIZE
	var screen: Control = scene.instantiate()
	setup.call(screen)
	screen.tree_exiting.connect(window.queue_free)
	window.add_child(screen)
	(Engine.get_main_loop() as SceneTree).root.add_child(window)
	return screen
