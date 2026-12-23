## The weather of the planet events on the map board, one shader of Weather.SHADERS for
## each event, between the land and the far dots. It lies faintly over an announced
## event's area, rolls in when the event strikes and drifts off when it ends. The board
## places and scales the layer like its other layers in hex radii, around its anchor.
##
##   layer.cover(drawn, anchor)  # each time the board picks new hexes
##   layer.show_events(events)   # each entry as HexBoard.show_weather() takes it
##   layer.advance(delta)        # while time flows
extends Node2D

const Weather := preload("res://src/render/weather/weather.gd")
const MapPlane := preload("res://src/game/map_plane.gd")

## An announced event's weather shows from HINT_FROM and grows to HINT_TO over HINT_SECONDS.
const HINT_FROM := 0.12
const HINT_TO := 0.32
const HINT_SECONDS := 4.0
## A striking event rolls in over ROLL_SECONDS, and one that left the list drifts off over
## GONE_SECONDS.
const ROLL_SECONDS := 2.0
const GONE_SECONDS := 3.0
## Far out the weather keeps this much of its fine grain.
const MIN_DETAIL := 0.35
## Between the lattice's hex centers, in hex radii: SQRT3 / 2 across, 1.5 down. See _key().
const KEY_STEP := Vector2(MapPlane.SQRT3 / 2.0, 1.5)

## How often a mesh was built, for the tests.
var mesh_builds: int = 0

## Event key → {"event": its entry, "regions": its regions as a set, "material", "node",
## "copy": its BackBufferCopy, "item": the canvas item of its mesh, "center": the point of
## the plane at its center, "reach", "moved": the anchor's moves since it first showed,
## "leaving": whether it left the list, "t", "hint", "roll", "gone", "mesh": see mesh_of()}.
var _shown: Dictionary = {}
## The board's drawn hexes, as HexBoard._drawn holds them, and the anchor they lie around.
var _drawn: Array[Dictionary] = []
var _anchor := Vector2.ZERO
## Lattice key of each drawn hex → the hex.
var _by_key: Dictionary = {}
## Uniform → value, the same for every event, such as the bend.
var _shared: Dictionary = {}


## The board picked new hexes around a new anchor: every mesh is built again.
func cover(drawn: Array[Dictionary], anchor: Vector2) -> void:
	var moved := anchor - _anchor
	_drawn = drawn
	_anchor = anchor
	_by_key = {}
	for hex: Dictionary in drawn:
		_by_key[_key(_plane_point(hex))] = hex
	for key: String in _shown:
		var state: Dictionary = _shown[key]
		state["moved"] += moved
		_build_mesh(state)
		_place_origin(state)


## The anchor moved by the map's width as the view wrapped: the drawn hexes stay, and no
## weather moves.
func wrap(anchor: Vector2) -> void:
	_anchor = anchor
	_by_key = {}
	for hex: Dictionary in _drawn:
		_by_key[_key(_plane_point(hex))] = hex
	for key: String in _shown:
		_place_origin(_shown[key])


## Shows the weather of each event, as HexBoard.show_weather() takes them. An event that
## left the list drifts off.
func show_events(events: Array[Dictionary]) -> void:
	var listed := {}
	for event: Dictionary in events:
		var key: String = event["key"]
		listed[key] = true
		if not _shown.has(key):
			_shown[key] = _new_state(event)
			continue
		var state: Dictionary = _shown[key]
		var regions := _as_set(event["regions"])
		state["event"] = event
		state["leaving"] = false
		state["gone"] = 0.0
		if regions != state["regions"]:
			state["regions"] = regions
			_place_center(state)
			_build_mesh(state)
			_place_origin(state)
	for key: String in _shown:
		if not listed.has(key):
			(_shown[key] as Dictionary)["leaving"] = true
	_set_times()


## Moves every weather on by delta seconds. The board calls it only while time flows.
func advance(delta: float) -> void:
	var ended: Array[String] = []
	for key: String in _shown:
		var state: Dictionary = _shown[key]
		var event: Dictionary = state["event"]
		state["t"] += delta
		if state["leaving"]:
			state["gone"] = minf(1.0, state["gone"] + delta / GONE_SECONDS)
			if state["gone"] >= 1.0:
				ended.append(key)
		elif event["striking"]:
			state["roll"] = minf(1.0, state["roll"] + delta / ROLL_SECONDS)
		else:
			var grow := (HINT_TO - HINT_FROM) / HINT_SECONDS * delta
			state["hint"] = minf(HINT_TO, state["hint"] + grow)
	for key: String in ended:
		_free_state(_shown[key])
		_shown.erase(key)
	_set_times()


## Sets the uniform on every event's weather, now and for those to come.
func share(uniform: String, value: Variant) -> void:
	if _shared.get(uniform) == value:
		return
	_shared[uniform] = value
	for key: String in _shown:
		(_shown[key]["material"] as ShaderMaterial).set_shader_parameter(uniform, value)


## The keys of the events whose weather shows, an ended one too until it has drifted off.
func shown_keys() -> Array[String]:
	var keys: Array[String] = []
	keys.assign(_shown.keys())
	return keys


## The value of a uniform of the event's weather.
func uniform_of(key: String, uniform_name: String) -> Variant:
	return (_shown[key]["material"] as ShaderMaterial).get_shader_parameter(uniform_name)


## The mesh of the event's weather: the points, in hex radii around the anchor, and the
## weight of each, its red.
func mesh_of(key: String) -> Dictionary:
	return _shown[key].get("mesh", {})


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for key: String in _shown:
			RenderingServer.free_rid(_shown[key]["item"])


func _new_state(event: Dictionary) -> Dictionary:
	var material := ShaderMaterial.new()
	material.shader = Weather.SHADERS[event["event_id"]]
	material.set_shader_parameter("grain", Weather.grain())
	for uniform_name: String in _shared:
		material.set_shader_parameter(uniform_name, _shared[uniform_name])
	# The copy before each event's weather holds the land and the weather under it, so two
	# events that overlap both show.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var node := Node2D.new()
	node.material = material
	add_child(node)
	# A canvas item of the node's own, which Godot does not clear when the node draws again.
	var item := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item, node.get_canvas_item())
	RenderingServer.canvas_item_set_use_parent_material(item, true)
	var state := {
		"event": event,
		"regions": _as_set(event["regions"]),
		"material": material,
		"node": node,
		"copy": copy,
		"item": item,
		"moved": Vector2.ZERO,
		"leaving": false,
		"t": 0.0,
		"hint": HINT_FROM,
		"roll": 0.0,
		"gone": 0.0,
	}
	_place_center(state)
	_build_mesh(state)
	_place_origin(state)
	return state


func _free_state(state: Dictionary) -> void:
	RenderingServer.free_rid(state["item"])
	(state["node"] as Node).free()
	(state["copy"] as Node).free()


func _set_times() -> void:
	for key: String in _shown:
		var state: Dictionary = _shown[key]
		var material: ShaderMaterial = state["material"]
		for uniform_name: String in ["t", "hint", "roll", "gone"]:
			material.set_shader_parameter(uniform_name, state[uniform_name])


## The event's center and reach, worked out once for its regions. regions is sorted by id,
## so its first hex is only where the sum starts: the copies of all its hexes nearest to
## that one are averaged, and the hex nearest the average is the center.
func _place_center(state: Dictionary) -> void:
	var regions: Array = state["event"]["regions"]
	if regions.is_empty():
		state["center"] = Vector2.ZERO
		state["reach"] = 1.0
		return
	var first := MapPlane.hex_center(regions[0])
	var copies := PackedVector2Array()
	var sum := Vector2.ZERO
	for region: int in regions:
		var copy := MapPlane.nearest_copy(MapPlane.hex_center(region), first)
		copies.append(copy)
		sum += copy
	var average := sum / copies.size()
	var center := copies[0]
	for copy: Vector2 in copies:
		if copy.distance_to(average) < center.distance_to(average):
			center = copy
	var reach := 0.0
	for copy: Vector2 in copies:
		reach = maxf(reach, copy.distance_to(center))
	state["center"] = center
	state["reach"] = reach + 1.0
	(state["material"] as ShaderMaterial).set_shader_parameter("reach", state["reach"])


## Where the event's weather lies around its center: a regional event's around its center's
## copy nearest the anchor, a global event's where the anchor was when it first showed.
func _place_origin(state: Dictionary) -> void:
	var origin: Vector2 = state["moved"]
	if not state["event"]["global"]:
		origin = _anchor - MapPlane.nearest_copy(state["center"], _anchor)
	(state["material"] as ShaderMaterial).set_shader_parameter("origin", origin)


## Builds the event's mesh and sends it in one call. Each hex is a fan of six triangles
## around its center; the red of a point is its weight: at the center 1 inside the area and
## 0 in the ring around it, and at a corner the share of the three hexes meeting there that
## are inside. A corner's weight comes from its place on the plane, so every hex that shares
## it, upright or upside down past a pole, gives it the same.
func _build_mesh(state: Dictionary) -> void:
	mesh_builds += 1
	var item: RID = state["item"]
	RenderingServer.canvas_item_clear(item)
	var inside := {}
	var hexes: Array[Dictionary] = []
	var global: bool = state["event"]["global"]
	if global:
		hexes = _drawn
	else:
		var regions: Dictionary = state["regions"]
		for hex: Dictionary in _drawn:
			if regions.has(hex["id"]):
				inside[_key(_plane_point(hex))] = true
				hexes.append(hex)
		var ring := {}
		for key: Vector2i in inside:
			for side: int in 6:
				var across := _key(_lattice_point(key) + _across(side))
				if not inside.has(across) and _by_key.has(across):
					ring[across] = true
		for key: Vector2i in ring:
			hexes.append(_by_key[key])
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for hex: Dictionary in hexes:
		var at: Vector2 = hex["at"]
		var plane := _plane_point(hex)
		var start := points.size()
		points.append(at)
		colors.append(_weight_color(1.0 if global or inside.has(_key(plane)) else 0.0))
		for corner: int in 6:
			points.append(at + _corner(corner))
			var weight := 1.0 if global else _corner_weight(inside, plane, corner)
			colors.append(_weight_color(weight))
			indices.append(start)
			indices.append(start + 1 + corner)
			indices.append(start + 1 + (corner + 1) % 6)
	state["mesh"] = {"points": points, "colors": colors}
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(item, indices, points, colors)


## The share of the three hexes at the hex's corner that are inside.
func _corner_weight(inside: Dictionary, plane: Vector2, corner: int) -> float:
	var count := 1 if inside.has(_key(plane)) else 0
	for side: int in [posmod(corner - 1, 6), corner]:
		count += 1 if inside.has(_key(plane + _across(side))) else 0
	return count / 3.0


static func _weight_color(weight: float) -> Color:
	return Color(weight, 0.0, 0.0, 1.0)


## The corner of a hex of radius 1 around its center, as MapPlane.corners() orders them.
static func _corner(corner: int) -> Vector2:
	var angle := deg_to_rad(60.0 * corner - 90.0)
	return Vector2(cos(angle), sin(angle))


## From a hex's center to the center of the hex drawn across its side, as MapPlane.corners()
## numbers the sides: side i runs from corner i to corner i + 1.
static func _across(side: int) -> Vector2:
	var angle := deg_to_rad(60.0 * side - 60.0)
	return Vector2(cos(angle), sin(angle)) * MapPlane.SQRT3


func _plane_point(hex: Dictionary) -> Vector2:
	var at: Vector2 = hex["at"]
	return _anchor + at


## Every hex of the plane, on every sheet, has its center on one lattice: x a multiple of
## KEY_STEP.x, and y 1 plus a multiple of KEY_STEP.y. The key is the point's place on it.
static func _key(point: Vector2) -> Vector2i:
	return Vector2i(roundi(point.x / KEY_STEP.x), roundi((point.y - 1.0) / KEY_STEP.y))


static func _lattice_point(key: Vector2i) -> Vector2:
	return Vector2(key.x * KEY_STEP.x, 1.0 + key.y * KEY_STEP.y)


static func _as_set(ids: Array) -> Dictionary:
	var ids_set := {}
	for id: int in ids:
		ids_set[id] = true
	return ids_set
