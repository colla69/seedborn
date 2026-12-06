## Renders one screen at the phone size, 720 by 1280, into a PNG, so a pull request can
## show what the player sees. It needs a renderer: run it through scripts/screenshot.sh,
## which leaves out --headless. The window's own size does not matter.
##
##   ./scripts/screenshot.sh build/shots/guide.png map 42 press=LegendButton scroll=LegendScroll
##
## Arguments after "--": the PNG path, the screen (debug, map, tree or book), the seed, then
## steps in order:
## - turns=N: play N turns with ScriptedPlay before the screen opens;
## - press=Name: press the button with this node name (unique names work without the %);
## - scroll=Name: scroll the ScrollContainer with this node name to its end;
## - wait=S: wait S seconds, such as for a panel that slides in.
extends SceneTree

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SCENES := {
	"debug": "res://src/main.tscn",
	"map": "res://src/game/map_screen.tscn",
	"tree": "res://src/game/tree_screen.tscn",
	"book": "res://src/story/book_screen.tscn",
}
## Long enough for the slide of a panel after a press.
const SETTLE_SECONDS := 0.6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or not SCENES.has(args[1]):
		_fail(
			(
				"usage: <out.png> <%s> <seed> [turns=N] [press=Name] [scroll=Name] [wait=S]"
				% "|".join(SCENES.keys())
			)
		)
		return
	var out: String = args[0]
	var screen_name: String = args[1]
	var world_seed := int(args[2])
	var steps := args.slice(3)
	var game := GameState.new_game(world_seed, true)
	for step: String in steps:
		if step.begins_with("turns="):
			for turn: int in int(step.trim_prefix("turns=")):
				ScriptedPlay.play_turn(game)
	var setup := func(screen: Control) -> void: screen.start_with(game)
	if screen_name == "debug":
		setup = func(screen: Control) -> void: screen.start_with(world_seed, true)
	var phone := Phone.open(load(SCENES[screen_name]) as PackedScene, setup)
	phone.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	for step: String in steps:
		var problem: String = await _do(screen, step)
		if problem != "":
			_fail(problem)
			return
	await Phone.lay_out()
	await create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var error := phone.get_texture().get_image().save_png(out)
	if error != OK:
		_fail("could not save %s: %s" % [out, error_string(error)])
		return
	print("saved %s" % out)
	quit()


## Runs one step on the open screen; returns what went wrong, or "".
func _do(screen: Control, step: String) -> String:
	var value := step.get_slice("=", 1)
	if step.begins_with("press="):
		var button := screen.find_child(value, true, false) as BaseButton
		if button == null:
			return "no button named %s" % value
		button.pressed.emit()
		await create_timer(SETTLE_SECONDS).timeout
	elif step.begins_with("scroll="):
		var scroll := screen.find_child(value, true, false) as ScrollContainer
		if scroll == null:
			return "no ScrollContainer named %s" % value
		await Phone.lay_out()
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	elif step.begins_with("wait="):
		await create_timer(float(value)).timeout
	elif not step.begins_with("turns="):
		return "unknown step %s" % step
	return ""


func _fail(message: String) -> void:
	printerr("screenshot: " + message)
	quit(1)
