## Saves the book screen at 720×1280 for the seeds of tools/print_books.gd, after the
## scripted play of tools/print_stories.gd, as build/shots/<dir>/seed_<n>.png. Needs a
## display, since the headless renderer draws nothing.
##   ./scripts/godot.sh --path . --script res://tools/book_shots.gd -- after
extends SceneTree

const PrintStories := preload("res://tools/print_stories.gd")
const PrintBooks := preload("res://tools/print_books.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const BOOK_SCREEN := preload("res://src/story/book_screen.tscn")
const SIZE := Vector2i(720, 1280)


func _initialize() -> void:
	_shoot_all.call_deferred()


func _shoot_all() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := "res://build/shots/%s" % (args[0] if not args.is_empty() else "now")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for world_seed: int in PrintBooks.SEEDS:
		var game := GameState.new_game(world_seed, true)
		for turn: int in PrintStories.BOOK_TURNS:
			if game.populations.is_empty():
				break
			ScriptedPlay.play_turn(game)
		# As tests/ui/phone.gd opens a screen: the screen goes into the viewport before the
		# viewport enters the tree, so its anchors take the phone's size.
		var viewport := SubViewport.new()
		viewport.size = SIZE
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var screen: Control = BOOK_SCREEN.instantiate()
		screen.start_with(game)
		viewport.add_child(screen)
		root.add_child(viewport)
		for frame: int in 4:
			await process_frame
		var path := "%s/seed_%d.png" % [folder, world_seed]
		viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
		print("saved ", path)
		viewport.queue_free()
		await process_frame
	quit()
