## Opens a screen the size of a phone, so a test sees what the player sees. The headless
## test window is 1280 by 1280, much wider than a phone, so a screen opened in it hides
## everything that would not fit: open every screen test that looks at layout through here.
##
##   var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
##   await Phone.lay_out()
##   assert_eq(Phone.problems(phone), [])
##   phone.free()
extends RefCounted

## The project's viewport: window/size/viewport_width and viewport_height.
const SIZE := Vector2i(720, 1280)
## A tap target needs this height, in viewport pixels: about 48 dp on a typical phone.
const MIN_TAP_HEIGHT := 88.0
## A button that shows only an icon, such as those in the map's top bar, may be this low:
## still well above 48 dp, and it leaves the stats beside it room.
const ICON_TAP_HEIGHT := 76.0
## A notice that spans the screen, such as an event banner on the map (meta NOTICE_META),
## is as tall as its text, decided 11 Dec 2026: one line of text and its margins.
const NOTICE_TAP_HEIGHT := 40.0
const NOTICE_META: StringName = preload("res://src/game/event_banner.gd").NOTICE_META
## Rounding in the containers may put a control this far past an edge.
const SLACK := 1.0
## A ScrollContainer with this meta set to true is a map that pans both ways, such as the
## skill tree: its content may be wider than the screen. Only buttons in it are checked.
const PAN_META := &"pans_both_ways"
const DragScroll := preload("res://src/ui/drag_scroll.gd")


## A SubViewport of SIZE in the scene tree, with the scene in it. setup runs on the screen
## before it enters the tree. Free the returned viewport, not the screen.
static func open(scene: PackedScene, setup: Callable) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	var screen: Control = scene.instantiate()
	setup.call(screen)
	viewport.add_child(screen)
	(Engine.get_main_loop() as SceneTree).root.add_child(viewport)
	return viewport


static func screen_of(viewport: SubViewport) -> Control:
	return viewport.get_child(0) as Control


## Waits until the containers have placed their children. Three frames, because a wrapping
## label knows its height only after one, and a container then places it in the next.
static func lay_out() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for frame: int in 3:
		await tree.process_frame


## Waits until a slide of DragScroll, such as the skill tree's turn of a page, has ended,
## and the containers have placed their children after it.
static func settle() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(DragScroll.SLIDE_SECONDS + 0.1).timeout
	await lay_out()


## Everything on the screen that a player on a phone could not see or use, one line each:
## - a visible control that reaches past the screen, unless a ScrollContainer holds it;
## - a ScrollContainer whose content is wider than itself, since a phone screen scrolls
##   only up and down, unless the container is marked as a map to pan (PAN_META);
## - a visible button lower than MIN_TAP_HEIGHT, or ICON_TAP_HEIGHT for an icon button.
static func problems(viewport: SubViewport) -> Array[String]:
	var found: Array[String] = []
	var area := Rect2(Vector2.ZERO, Vector2(SIZE)).grow(SLACK)
	_check(screen_of(viewport), area, found)
	return found


## The regions whose hex the map screen's story strip or choice card covers, even in part.
static func hexes_under_the_story(screen: Control, game: RefCounted) -> Array[int]:
	var board: Control = screen.get_node("%Board")
	var covered: Array[int] = []
	for path: String in ["%StoryStrip", "%ChoiceCard"]:
		var panel: Control = screen.get_node(path)
		if not panel.visible:
			continue
		for region_id: int in game.region_map.regions.size():
			var hex: Rect2 = board.hex_rect(region_id)
			hex.position += board.global_position
			# The board clips its hexes, so only the part on it shows.
			hex = hex.intersection(board.get_global_rect())
			if (
				hex.has_area()
				and hex.intersects(panel.get_global_rect())
				and not covered.has(region_id)
			):
				covered.append(region_id)
	return covered


## The least height a player can tap this button at.
static func tap_height(button: BaseButton) -> float:
	if button.get_meta(NOTICE_META, false):
		return NOTICE_TAP_HEIGHT
	var plain := button as Button
	if plain != null and plain.text == "" and plain.icon != null:
		return ICON_TAP_HEIGHT
	return MIN_TAP_HEIGHT


static func _check(control: Control, area: Rect2, found: Array[String]) -> void:
	if not control.is_visible_in_tree():
		return
	var rect := control.get_global_rect()
	if not area.encloses(rect):
		found.append("%s reaches past the screen: %s" % [_path(control), rect])
	if control is BaseButton and rect.size.y < tap_height(control as BaseButton):
		found.append("%s is %d px high, too small to tap" % [_path(control), rect.size.y])
	if control is ScrollContainer:
		_check_scroll(control as ScrollContainer, found)
		return
	for child: Node in control.get_children():
		if child is Control:
			_check(child as Control, area, found)


## The content of a ScrollContainer may be taller than it, but not wider. Its children are
## checked against the container's width only, since they scroll up and down.
static func _check_scroll(scroll: ScrollContainer, found: Array[String]) -> void:
	if scroll.get_meta(PAN_META, false):
		_check_buttons(scroll, found)
		return
	var width := scroll.size.x + SLACK
	for child: Node in scroll.get_children():
		if not child is Control or not (child as Control).visible:
			continue
		var content := child as Control
		if content.size.x > width:
			found.append(
				(
					"%s is %d px wide in a %d px wide scroll area: it cannot scroll sideways"
					% [_path(content), content.size.x, scroll.size.x]
				)
			)
		var left := scroll.get_global_rect().position.x - SLACK
		for inner: Node in content.get_children():
			if inner is Control:
				_check_in_lane(inner as Control, left, left + width + SLACK, found)


static func _check_in_lane(
	control: Control, left: float, right: float, found: Array[String]
) -> void:
	if not control.is_visible_in_tree():
		return
	var rect := control.get_global_rect()
	if rect.position.x < left or rect.end.x > right:
		found.append("%s sticks out of its scroll area sideways: %s" % [_path(control), rect])
	if control is BaseButton and rect.size.y < tap_height(control as BaseButton):
		found.append("%s is %d px high, too small to tap" % [_path(control), rect.size.y])


static func _path(control: Control) -> String:
	return str(control.get_path()).trim_prefix("/root/")


static func _check_buttons(scroll: ScrollContainer, found: Array[String]) -> void:
	for node: Node in scroll.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.is_visible_in_tree() and button.size.y < tap_height(button):
			found.append("%s is %d px high, too small to tap" % [_path(button), button.size.y])
