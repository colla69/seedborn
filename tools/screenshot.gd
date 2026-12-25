## Renders one screen at the phone size, 720 by 1280, into a PNG, so a pull request can
## show what the player sees. It needs a renderer: run it through scripts/screenshot.sh,
## which leaves out --headless. The window's own size does not matter.
##
##   ./scripts/screenshot.sh build/shots/guide.png map 42 press=LegendButton scroll=LegendScroll
##
## Arguments after "--": the PNG path, the screen (debug, map, tree, book, or creature for
## the Debug page of the creature steps on the seed), the seed, then
## steps in order:
## - turns=N: play N turns with ScriptedPlay before the screen opens;
## - press=Name: press the button with this node name (unique names work without the %);
## - scroll=Name: scroll the ScrollContainer with this node name to its end;
## - show=Text: scroll so the Label with this text (internal children too) sits near the
##   top, such as a heading in the middle of the skill tree;
## - size=WxH: render at another size, such as size=1280x1280 for the wide layout;
## - wait=S: wait S seconds, such as for a panel that slides in;
## - fight=win or fight=lose: instead of the seed's world, open the species next to one
##   rival it would beat or lose to, from tests/game/fight_game.gd: the species is in
##   region 0, the rival in region 1;
## - tap=N: tap region N on the map, such as tap=0 tap=1 to open the menu on region 1;
## - trait=Id: on the screen creature, show the step of this trait on a walker; a press=
##   of a plan's button after it shows another plan.
##
##   ./scripts/screenshot.sh build/shots/attack.png map 3 fight=lose tap=0 tap=1
extends SceneTree

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")

const SCENES := {
	"debug": "res://src/main.tscn",
	"map": "res://src/game/map_screen.tscn",
	"tree": "res://src/game/three_tree_screen.tscn",
	"book": "res://src/story/book_screen.tscn",
	"creature": "res://tools/creature_steps.tscn",
}
## Long enough for the slide of a panel after a press.
const SETTLE_SECONDS := 0.6
## How far below the top of its ScrollContainer show= puts the label, so what is above it
## shows too.
const SHOW_MARGIN := 400


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or not SCENES.has(args[1]):
		_fail(
			(
				(
					"usage: <out.png> <%s> <seed> [turns=N] [press=Name] [scroll=Name]"
					+ " [show=Text] [size=WxH] [wait=S]"
					+ " [fight=win|lose] [tap=N]"
				)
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
		if step == "fight=win":
			game = FightGame.make(["fits"], ["fits", "never"])
		elif step == "fight=lose":
			game = FightGame.make(["fits", "never"], ["fits"])
		elif step.begins_with("turns="):
			for turn: int in int(step.trim_prefix("turns=")):
				ScriptedPlay.play_turn(game)
	var setup := func(screen: Control) -> void: screen.start_with(game)
	if screen_name == "debug":
		setup = func(screen: Control) -> void: screen.start_with(world_seed, true)
	var phone := Phone.open(load(SCENES[screen_name]) as PackedScene, setup)
	phone.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for step: String in steps:
		if step.begins_with("size="):
			var wh := step.trim_prefix("size=").split("x")
			phone.size = Vector2i(int(wh[0]), int(wh[1]))
	await Phone.lay_out()
	var problem: String = await run_steps(phone, steps)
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


## Runs the steps in order; returns what went wrong, or "". A press may swap the screen
## for another, so each step looks up the screen the phone shows now.
static func run_steps(phone: SubViewport, steps: Array) -> String:
	for step: String in steps:
		var problem: String = await _do(Phone.screen_of(phone), step)
		if problem != "":
			return problem
	return ""


## Runs one step on the open screen; returns what went wrong, or "".
static func _do(screen: Control, step: String) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var value := step.get_slice("=", 1)
	if step.begins_with("press="):
		var button := screen.find_child(value, true, false) as BaseButton
		if button == null:
			return "no button named %s" % value
		button.pressed.emit()
		await tree.create_timer(SETTLE_SECONDS).timeout
	elif step.begins_with("scroll="):
		var scroll := screen.find_child(value, true, false) as ScrollContainer
		if scroll == null:
			return "no ScrollContainer named %s" % value
		await Phone.lay_out()
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	elif step.begins_with("show="):
		var label := _label(screen, step.trim_prefix("show="))
		if label == null:
			return "no label with the text %s" % step.trim_prefix("show=")
		var node: Node = label
		while node != null and not node is ScrollContainer:
			node = node.get_parent()
		if node == null:
			return "the label %s is in no ScrollContainer" % label.text
		var scroll := node as ScrollContainer
		scroll.scroll_vertical = (
			int(label.global_position.y - scroll.global_position.y) - SHOW_MARGIN
		)
		await tree.process_frame
		await tree.process_frame
	elif step.begins_with("trait="):
		var page := screen.find_child("CreatureSteps", true, false)
		if page == null or page.call("index_of", value) < 0:
			return "no creature step for the trait %s" % value
		page.call("choose", page.call("index_of", value), CreatureForm.PLANS[0])
		await tree.create_timer(SETTLE_SECONDS).timeout
	elif step.begins_with("wait="):
		await tree.create_timer(float(value)).timeout
	elif step.begins_with("tap="):
		var board := screen.find_child("Board", true, false) as Control
		if board == null or not board.has_signal("region_tapped"):
			return "no map board to tap"
		board.region_tapped.emit(int(value))
		await tree.process_frame
	elif not (
		step.begins_with("turns=") or step.begins_with("size=") or step.begins_with("fight=")
	):
		return "unknown step %s" % step
	return ""


func _fail(message: String) -> void:
	printerr("screenshot: " + message)
	quit(1)


## The first Label with this text, searching internal children too: the skill tree adds its
## band headings as internal children.
static func _label(node: Node, text: String) -> Label:
	if node is Label and (node as Label).text == text:
		return node
	for child: Node in node.get_children(true):
		var found := _label(child, text)
		if found != null:
			return found
	return null
