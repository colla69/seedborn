## Lets the browser tests in web-tests/ see the game. In the web build with ?test=1 in the
## address, every frame writes the current screen to window.__seedborn as JSON: its name,
## its scroll position, and where each visible button and each of TAP_AREAS is, in CSS
## pixels of the page. In
## every other build it does nothing. With ?test=1&seed=42 the first game plays that seed,
## so a test does not depend on a random planet. With ?test=1&creature_size=96 the creature
## steps page of Debug draws pictures of 96 × 96 pixels, for a browser that draws on the
## processor. With ?test=1&creature_steps=a,b that page draws the steps a and b after the
## first one, one after another.
##
##   window.__seedborn = {"screen": "Main", "scroll": [0, 120],
##       "buttons": {"BackButton": [24, 64, 200, 96]}}
extends Node

const NO_SEED := -1
const NO_SIZE := -1
## Controls that take a tap without being a button: the top bar's values, which open the
## Species sheet, and the creature on it.
const TAP_AREAS: Array[String] = ["Values", "Creature"]


func _ready() -> void:
	set_process(_is_test_page())


## The seed the test page asks for with seed=N, or NO_SEED.
static func requested_seed() -> int:
	if not _is_test_page():
		return NO_SEED
	return seed_in_query(str(JavaScriptBridge.eval("window.location.search")))


## The picture size the test page asks for with creature_size=N, or NO_SIZE.
static func requested_creature_size() -> int:
	if not _is_test_page():
		return NO_SIZE
	return creature_size_in_query(str(JavaScriptBridge.eval("window.location.search")))


## The N of seed=N in a query such as "?test=1&seed=42", or NO_SEED.
static func seed_in_query(query: String) -> int:
	return _number_in_query(query, "seed", NO_SEED)


## The N of creature_size=N in a query such as "?test=1&creature_size=96", or NO_SIZE.
static func creature_size_in_query(query: String) -> int:
	var size := _number_in_query(query, "creature_size", NO_SIZE)
	return size if size > 0 else NO_SIZE


## The steps the test page asks the creature steps page to draw, one after another, with
## creature_steps=a,b: trait ids, in order.
static func requested_creature_steps() -> Array[String]:
	if not _is_test_page():
		return []
	return creature_steps_in_query(str(JavaScriptBridge.eval("window.location.search")))


## The ids of creature_steps=a,b in a query such as "?test=1&creature_steps=a,b".
static func creature_steps_in_query(query: String) -> Array[String]:
	var ids: Array[String] = []
	for pair: String in query.trim_prefix("?").split("&"):
		var value := pair.trim_prefix("creature_steps=")
		if value != pair:
			for id: String in value.split(",", false):
				ids.append(id)
	return ids


static func _number_in_query(query: String, key: String, missing: int) -> int:
	for pair: String in query.trim_prefix("?").split("&"):
		var value := pair.trim_prefix(key + "=")
		if value != pair and value.is_valid_int() and int(value) >= 0:
			return int(value)
	return missing


static func _is_test_page() -> bool:
	return (
		OS.has_feature("web")
		and str(JavaScriptBridge.eval("window.location.search")).contains("test=1")
	)


func _process(_delta: float) -> void:
	var screen := get_tree().current_scene as Control
	if screen == null:
		return
	# The map opens the tree over itself; the tests see the tree as the screen.
	if screen.has_method("shown_screen"):
		screen = screen.shown_screen()
	JavaScriptBridge.eval("window.__seedborn = %s;" % JSON.stringify(state_of(screen)))


## The screen as the tests read it. Rects are [x, y, width, height] in CSS pixels.
static func state_of(screen: Control) -> Dictionary:
	var to_page := _to_page(screen)
	var buttons := {}
	for node: Node in screen.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.is_visible_in_tree():
			var rect := to_page * button.get_global_rect()
			buttons[String(button.name)] = [
				rect.position.x, rect.position.y, rect.size.x, rect.size.y
			]
	var scroll := [0, 0]
	var scroll_node := screen.find_child("Scroll", true, false) as ScrollContainer
	if scroll_node != null:
		scroll = [scroll_node.scroll_horizontal, scroll_node.scroll_vertical]
	var state := {"screen": String(screen.name), "scroll": scroll, "buttons": buttons}
	# Frames drawn since the start, so a test can count frames per second.
	state["frames"] = Engine.get_frames_drawn()
	# Calls to the graphics card for the last frame. A headless test cannot count them.
	state["draw_calls"] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	# Whether the map's time runs, so a test can see a sideways phone hold it.
	if screen.has_method("clock_runs"):
		state["clock_runs"] = screen.call("clock_runs")
	# The map's zoom, as its hex radius in viewport pixels, so a test can see a pinch work.
	var board := screen.find_child("Board", true, false)
	if board != null and "zoom_radius" in board:
		state["zoom"] = board.get("zoom_radius")
	# Where the places that take a tap but are no button are, while they show.
	var areas := {}
	for area_name: String in TAP_AREAS:
		var area := screen.find_child(area_name, true, false) as Control
		if area != null and area.is_visible_in_tree():
			var rect := to_page * area.get_global_rect()
			areas[area_name] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	state["areas"] = areas
	# The zoom of the creature over the whole screen, while it is open.
	var full := screen.find_child("CreatureFullView", true, false) as Control
	if full != null and full.is_visible_in_tree():
		state["creature_zoom"] = full.call("zoom")
	# How many stars the globe page's sky holds, while the page is open.
	var stars := screen.find_child("Starfield", true, false) as Control
	if stars != null and stars.is_visible_in_tree():
		state["stars"] = stars.call("star_count")
	# The creature steps of Debug: body plan → the milliseconds of its last drawing.
	var steps := screen.find_child("CreatureSteps", false, false)
	if steps != null:
		state["creature_ms"] = steps.call("times")
		state["creature_cannot_draw"] = steps.call("cannot_draw")
		state["creature_steps_drawn"] = steps.call("drawn_steps")
		state["creature_tall_size"] = steps.call("tall_size")
	return state


## Viewport pixels to CSS pixels: the stretch to window pixels, then the device pixel ratio.
static func _to_page(screen: Control) -> Transform2D:
	var ratio := 1.0
	if OS.has_feature("web"):
		ratio = float(JavaScriptBridge.eval("window.devicePixelRatio"))
	return (
		Transform2D.IDENTITY.scaled(Vector2.ONE / ratio)
		* screen.get_viewport().get_final_transform()
	)
