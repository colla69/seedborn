## Puts one full screen in the place of another, such as the debug screen and the globe preview.
##
##   var preview: Control = load("res://src/render/globe_preview.tscn").instantiate()
##   preview.start_with(world_seed, mild)
##   ScreenSwap.replace(self, preview)
extends RefCounted


## The old screen leaves the tree at once, so the new one can take its name.
static func replace(old_screen: Node, new_screen: Node) -> void:
	var tree := old_screen.get_tree()
	var was_current := tree.current_scene == old_screen
	var parent := old_screen.get_parent()
	parent.remove_child(old_screen)
	parent.add_child(new_screen)
	if was_current:
		tree.current_scene = new_screen
	old_screen.queue_free()
