# gdlint: disable=max-public-methods
# The map screen and its panels ask the board about every mark it draws.
## Draws the region map as hexes in their biome colors, each population as a circle and a
## number, each rival's population the same way in the rival's color, and reports which hex
## the player taps. It only draws: the game state lives in the map screen.
##
##   board.setup(game.region_map, game.world_seed)
##   board.show_populations(game.populations, true)
extends Control

signal region_tapped(region_id: int)

const RegionMap := preload("res://src/world/region_map.gd")
const GameState := preload("res://src/game/game_state.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const BIOME_TILES := preload("res://src/render/biome_tiles.gdshader")

const BIOME_COLORS := {
	"plains": Color("7fb069"),
	"highlands": Color("a39171"),
	"deep_caves": Color("4a4058"),
	"open_sea": Color("2e5e8c"),
	"shallows": Color("4fa3b8"),
	"ice_sheet": Color("cfe3ea"),
	"volcanic_vents": Color("8c3b2e"),
	"lava_field": Color("d9622b"),
	"crystal_spires": Color("b48ee0"),
	"dust_desert": Color("d8b86a"),
}
const UNKNOWN_BIOME_COLOR := Color("808080")
## The shader's index for a biome not in BIOME_COLORS, which gets a plain soft noise.
const UNKNOWN_BIOME_INDEX := 10
## How far the seed may shift each biome's texture, in pattern units. Small, since the
## shader's sin-based hash loses precision on phone GPUs for large positions.
const TILE_SHIFT_RANGE := 64
## The hex across each side of a pointy-top hex, as offsets (column on an even row, row,
## column on an odd row). Side i runs from corner i to corner i + 1 of corners(). Odd rows
## sit half a hex to the right, so a diagonal neighbour's column depends on the row.
const SIDE_NEIGHBOURS: Array[Vector3i] = [
	Vector3i(0, -1, 1),
	Vector3i(1, 0, 1),
	Vector3i(0, 1, 1),
	Vector3i(-1, 1, 0),
	Vector3i(-1, 0, -1),
	Vector3i(-1, -1, 0),
]
const LIT_COLOR := Color("ffe14d")
## The selected hex lifts off the map: it grows to LIFT_SCALE around its center and floats
## over its neighbours on a soft shadow, LIFT_SHADOW_OFFSET below it, with a short spring.
const LIFT_SCALE := 1.2
const LIFT_SHADOW_OFFSET := Vector2(0, 14)
const LIFT_SHADOW_COLOR := Color(0, 0, 0, 0.6)
## The shadow is LIFT_SHADOW_LAYERS hexes, each LIFT_SHADOW_SPREAD wider than the next, so
## its rim fades out.
const LIFT_SHADOW_LAYERS := 3
const LIFT_SHADOW_SPREAD := 0.04
const LIFT_SECONDS := 0.24
## Outlines a hex an upcoming event will hit.
const WARNING_COLOR := Color("ff8c1a")
## Tints a hex an active event hits.
const STRUCK_COLOR := Color(0.85, 0.1, 0.1, 0.45)
## Darkens a hex the species may not enter yet.
const CLOSED_COLOR := Color(0, 0, 0, 0.55)
## Outlines a hex where a fight with a rival has just ended, and fades. The fight's icon
## stays on the hex in this color until the next stretch of time starts.
const FIGHT_COLOR := Color("ff2d2d")
const FIGHT_ICON := preload("res://assets/icons/fight.svg")
## How long a fight's outline stays at full strength, then how long it takes to fade.
const FIGHT_HOLD_SECONDS := 1.0
const FIGHT_FADE_SECONDS := 1.0
const EDGE_COLOR := Color(0, 0, 0, 0.4)
const POPULATION_COLOR := Color(0.1, 0.1, 0.1, 0.55)
const NUMBER_COLOR := Color.WHITE
## Each rival's circles, by its index in the game's rivals. Bright, so none hides on a biome.
const RIVAL_COLORS: Array[Color] = [Color("ff4fa3"), Color("9b5cff"), Color("00e5ff")]
const RIVAL_EDGE_COLOR := Color(0, 0, 0, 0.8)
const OUTLINE_WIDTH := 6.0
const EDGE_WIDTH := 2.0
const NUMBER_SIZE := 26
## A region's predators: a red badge with their number at the top of the hex. The fight
## icon takes the same box at the bottom of the hex.
const PREDATOR_COLOR := Color("b3261e")
const PREDATOR_NUMBER_SIZE := 20
## The badge's half size and its center's height above the hex center, as shares of the
## hex radius.
const PREDATOR_BADGE := 0.22
const PREDATOR_LIFT := 0.6
## A spark to collect: a glowing star at the top right of the hex, clear of the number,
## the predator badge and a rival's circle. Its glow pulses once every SPARK_PULSE_SECONDS.
const SPARK_COLOR := Color("fff6c2")
const SPARK_GLOW_COLOR := Color("ffd23f")
## The spark's center right of and above the hex center, and its half size, as shares of
## the hex radius.
const SPARK_OFFSET := Vector2(0.5, -0.42)
const SPARK_SIZE := 0.2
const SPARK_PULSE_SECONDS := 1.2
## A shrinking region: a down-pointing triangle at the bottom left of the hex, the spark's
## place mirrored, so it covers neither the predator badge, the fight icon nor the spark.
const SHRINK_COLOR := Color("ff5a4f")
const SHRINK_OFFSET := Vector2(-0.5, 0.42)
const SHRINK_SIZE := 0.16
## Every mark _draw puts on a hex, in the order the Map guide lists them. The Map guide
## builds one row from each, so a mark added to _draw belongs here too, or the guide
## cannot explain it. swatch holds the LegendPanel.Swatch fields that draw the mark on a
## plain hex. A mark with per_rival gets one row per rival, in that rival's color.
const MARKS: Array[Dictionary] = [
	{
		"id": "Lit",
		"title": "Reachable",
		"line": "Your species can spread or move here.",
		"swatch": {"outline": LIT_COLOR},
	},
	{
		"id": "Selected",
		"title": "Selected",
		"line": "The hex you tapped: it lifts off the map.",
		"swatch": {"lift": true, "shadow": LIFT_SHADOW_COLOR},
	},
	{
		"id": "Warning",
		"title": "Event coming",
		"line": "An event will strike here soon.",
		"swatch": {"inset": WARNING_COLOR},
	},
	{
		"id": "Struck",
		"title": "Event",
		"line": "An event strikes here now.",
		"swatch": {"tint": STRUCK_COLOR}
	},
	{
		"id": "Closed",
		"title": "Closed",
		"line": "Your species needs a new trait to enter.",
		"swatch": {"tint": CLOSED_COLOR},
	},
	{
		"id": "Population",
		"title": "Population",
		"line": "How many of your species live here.",
		"swatch": {"circle": POPULATION_COLOR},
	},
	{
		"id": "Rival",
		"title": "Rival",
		"line": "A rival species, and how many of them live here.",
		"swatch": {"circle": RIVAL_COLORS[0], "circle_edge": RIVAL_EDGE_COLOR},
		"per_rival": true,
	},
	{
		"id": "Shared",
		"title": "Shared",
		"line": "You and a neighbour live here. Each has less room to grow.",
		"swatch":
		{
			"circle": POPULATION_COLOR,
			"side_circle": RIVAL_COLORS[0],
		},
	},
	{
		"id": "Predators",
		"title": "Predators",
		"line": "Predators here, and how many.",
		"swatch": {"badge": PREDATOR_COLOR},
	},
	{
		"id": "Fight",
		"title": "Fight",
		"line": "A fight with a rival happened here in this stretch of time.",
		"swatch": {"icon": FIGHT_ICON, "icon_color": FIGHT_COLOR},
	},
	{
		"id": "Spark",
		"title": "Spark",
		"line": "Tap to collect evolution points.",
		"swatch": {"spark": SPARK_COLOR, "spark_glow": SPARK_GLOW_COLOR},
	},
	{
		"id": "Shrinking",
		"title": "Shrinking",
		"line": "Your life here dies faster than it is born. Tap the hex to see why.",
		"swatch": {"shrink": SHRINK_COLOR},
	},
]
## The biggest circle, for a full region, as a share of the hex radius.
const MAX_CIRCLE := 0.8
## In a shared region the species' circle moves left and the rival's right by this share
## of the hex radius, and both shrink by SHARED_SCALE. Then neither covers the other's
## number, and even a full circle stays inside the hex, 0.87 radii wide on each side.
const SHARED_SHIFT := 0.42
const SHARED_SCALE := 0.5

## From 0 to 1, how far the drawing has moved from the old populations to the new ones.
var blend: float = 1.0:
	set(value):
		blend = value
		_redraw()
var selected: int = -1
var lit: Array[int] = []
## Hexes an upcoming event will hit.
var warned: Array[int] = []
## Hexes an active event hits.
var struck: Array[int] = []
## Hexes no unlocked trait opens yet.
var closed: Array[int] = []
## Region id → {"rival": index in the game's rivals, "size": int}, for each region a rival holds.
var rivals: Dictionary = {}
## Region id → the number of predators there.
var predators: Dictionary = {}
## Hexes where a fight happened in this stretch of time. Each shows the fight icon.
var fought: Array[int] = []
## Hexes with a spark to collect.
var sparks: Array[int] = []
## Hexes where the species dies faster than it is born.
var shrinking: Array[int] = []
## From 1 to 0, how strong the outline of the newest fights' hexes is as it fades.
var fight_glow: float = 0.0:
	set(value):
		fight_glow = value
		_redraw()
## From 0 to 1, how far the selected hex has lifted. The spring overshoots 1 for a moment.
var lift: float = 1.0:
	set(value):
		lift = value
		_redraw_lifted()
## False while the game is paused: then waves and lava stand still.
var time_flows: bool = true

var _fight_tween: Tween
## The hexes of the newest fights, outlined while fight_glow fades.
var _flashed: Array[int] = []
var _regions: Array[Dictionary] = []
var _from: Dictionary = {}
var _to: Dictionary = {}
var _tween: Tween
var _lift_tween: Tween
var _flow_time: float = 0.0
## Region id → biome id.
var _biomes: Dictionary = {}
## The hex fills, drawn behind the board with the biome shader, so the board's overlays,
## lines and marks stay above the texture.
var _fills := Control.new()
## The selected hex, lifted above the board in three layers: _lifted draws the shadow,
## its child _lifted_fill the biome fill with the shader, and its child _lifted_marks the
## hex's marks. The shadow and the marks get no shader, which would put a biome's pattern
## on them.
var _lifted := Control.new()
var _lifted_fill := Control.new()
var _lifted_marks := Control.new()
## Seconds the sparks have pulsed.
var _pulse_time: float = 0.0


func _init() -> void:
	_fills.show_behind_parent = true
	_fills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fills.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tiles := ShaderMaterial.new()
	tiles.shader = BIOME_TILES
	_fills.material = tiles
	_fills.draw.connect(_draw_fills)
	add_child(_fills)
	for layer: Control in [_lifted, _lifted_fill, _lifted_marks]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The board's fill material, so the seed's offsets and the flow time reach both.
	_lifted_fill.material = tiles
	_lifted.draw.connect(_draw_lift_shadow)
	_lifted_fill.draw.connect(_draw_lifted_fill)
	_lifted_marks.draw.connect(_draw_lifted_marks)
	_lifted.add_child(_lifted_fill)
	_lifted.add_child(_lifted_marks)
	add_child(_lifted)


func setup(region_map: RefCounted, world_seed: int) -> void:
	_regions = region_map.regions
	_biomes = {}
	for region: Dictionary in _regions:
		_biomes[region["id"]] = region["biome"]
	_fills.material.set_shader_parameter("biome_offsets", biome_offsets(world_seed))
	_fills.queue_redraw()
	_redraw()


## One shift of the texture for each biome in BIOME_COLORS, in their order, and a last one
## for any other biome. The same seed gives the same shifts.
static func biome_offsets(world_seed: int) -> PackedVector2Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "biome_tiles"))
	var offsets := PackedVector2Array()
	for index: int in UNKNOWN_BIOME_INDEX + 1:
		offsets.append(Vector2(rng.next_int(TILE_SHIFT_RANGE), rng.next_int(TILE_SHIFT_RANGE)))
	return offsets


## The sides of the hex that get an edge line: where it meets a hex of another biome, or
## the map's rim. A side between two hexes goes only to the one with the lower id, so no
## line is drawn twice.
func border_sides(region_id: int) -> Array[int]:
	var sides: Array[int] = []
	for side: int in SIDE_NEIGHBOURS.size():
		var across := neighbour_across(region_id, side)
		if across < 0:
			sides.append(side)
		elif across > region_id and _biomes.get(across) != _biomes.get(region_id):
			sides.append(side)
	return sides


## The id of the hex across a side of the hex, or -1 at the map's rim.
static func neighbour_across(region_id: int, side: int) -> int:
	var row := floori(region_id / float(RegionMap.columns))
	var offset := SIDE_NEIGHBOURS[side]
	var shift := offset.z if row % 2 == 1 else offset.x
	var column := posmod(region_id % RegionMap.columns + shift, RegionMap.columns)
	var across_row := row + offset.y
	if across_row < 0 or across_row >= RegionMap.rows:
		return -1
	return across_row * RegionMap.columns + column


func _process(delta: float) -> void:
	if time_flows:
		_flow_time += delta
		_fills.material.set_shader_parameter("flow_time", _flow_time)
	if sparks.is_empty():
		return
	_pulse_time += delta
	_redraw()


## With animate, the circles and numbers move from what is drawn now to the new values.
func show_populations(populations: Dictionary, animate: bool) -> void:
	_from = drawn_populations()
	_to = populations.duplicate()
	if _tween != null:
		_tween.kill()
	if animate and is_inside_tree():
		blend = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "blend", 1.0, 0.5)
	else:
		blend = 1.0


## A newly selected hex lifts with a short spring.
func show_selection(selected_id: int, lit_ids: Array[int]) -> void:
	var newly := selected_id >= 0 and selected_id != selected
	selected = selected_id
	lit = lit_ids
	_redraw()
	if not newly:
		return
	if _lift_tween != null:
		_lift_tween.kill()
	if not is_inside_tree():
		lift = 1.0
		return
	lift = 0.0
	_lift_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lift_tween.tween_property(self, "lift", 1.0, LIFT_SECONDS)


## The hex the lifted layer draws, or -1 when nothing is selected.
func lifted_region() -> int:
	return selected


## How much bigger the lifted hex is drawn than the others, now.
func lifted_scale() -> float:
	return lerpf(1.0, LIFT_SCALE, lift)


## Grows the board around the lifted hex's center by lifted_scale().
func lift_transform() -> Transform2D:
	var grow := lifted_scale()
	var center := center_of(lifted_region())
	return Transform2D(0.0, Vector2(grow, grow), 0.0, center * (1.0 - grow))


func show_events(warned_ids: Array[int], struck_ids: Array[int]) -> void:
	warned = warned_ids
	struck = struck_ids
	_redraw()


func show_closed(closed_ids: Array[int]) -> void:
	closed = closed_ids
	_redraw()


## game_rivals as GameState.rivals holds them.
func show_rivals(game_rivals: Array[Dictionary]) -> void:
	rivals = {}
	for index: int in game_rivals.size():
		var held: Dictionary = game_rivals[index]["populations"]
		for region_id: int in held:
			rivals[region_id] = {"rival": index, "size": held[region_id]}
	_redraw()


## Marks the hexes of new fights with the fight icon, beside the marks already there, and
## outlines them, holds the outline, then fades it. An empty list changes nothing.
func show_fights(region_ids: Array[int]) -> void:
	if region_ids.is_empty():
		return
	for region_id: int in region_ids:
		if not fought.has(region_id):
			fought.append(region_id)
	_flashed = region_ids
	if _fight_tween != null:
		_fight_tween.kill()
	fight_glow = 1.0
	if not is_inside_tree():
		return
	_fight_tween = create_tween()
	_fight_tween.tween_interval(FIGHT_HOLD_SECONDS)
	_fight_tween.tween_property(self, "fight_glow", 0.0, FIGHT_FADE_SECONDS)


## Takes every fight mark and outline off the board, as a new stretch of time starts.
func clear_fights() -> void:
	if _fight_tween != null:
		_fight_tween.kill()
	fought = []
	_flashed = []
	fight_glow = 0.0


func show_sparks(region_ids: Array[int]) -> void:
	sparks = region_ids
	_redraw()


## The box around the spark on the hex, on the board.
func spark_rect(region_id: int) -> Rect2:
	var radius := _radius()
	var half := Vector2.ONE * radius * SPARK_SIZE
	return Rect2(center_of(region_id) + SPARK_OFFSET * radius - half, half * 2.0)


## A four-pointed star in a soft glow in the box, glow from 0 to 1.
static func draw_spark(canvas: CanvasItem, box: Rect2, glow: float) -> void:
	var center := box.get_center()
	var reach := box.size.x / 2.0
	var halo := Color(SPARK_GLOW_COLOR, 0.25 + 0.35 * glow)
	canvas.draw_circle(center, reach * (0.8 + 0.4 * glow), halo)
	var star := PackedVector2Array()
	for point: int in 8:
		var angle := TAU * point / 8.0 - PI / 2.0
		var length := reach if point % 2 == 0 else reach * 0.3
		star.append(center + Vector2(cos(angle), sin(angle)) * length)
	canvas.draw_colored_polygon(star, SPARK_COLOR)


func show_shrinking(region_ids: Array[int]) -> void:
	shrinking = region_ids
	_redraw()


## The box around the shrink mark on the hex, on the board.
func shrink_rect(region_id: int) -> Rect2:
	var radius := _radius()
	var half := Vector2.ONE * radius * SHRINK_SIZE
	return Rect2(center_of(region_id) + SHRINK_OFFSET * radius - half, half * 2.0)


## A down-pointing triangle filling the box.
static func draw_shrink(canvas: CanvasItem, box: Rect2) -> void:
	var triangle := PackedVector2Array(
		[box.position, Vector2(box.end.x, box.position.y), Vector2(box.get_center().x, box.end.y)]
	)
	canvas.draw_colored_polygon(triangle, SHRINK_COLOR)


func show_predators(counts: Dictionary) -> void:
	predators = counts
	_redraw()


## The box of the predator badge on the hex, on the board.
func predator_rect(region_id: int) -> Rect2:
	return _badge_rect(region_id, -PREDATOR_LIFT)


## The box of the fight icon on the hex, on the board: the predator badge's box mirrored
## to the bottom of the hex, so both can show.
func fight_rect(region_id: int) -> Rect2:
	return _badge_rect(region_id, PREDATOR_LIFT)


## drop is the badge center's height below the hex center, as a share of the hex radius.
func _badge_rect(region_id: int, drop: float) -> Rect2:
	var radius := _radius()
	var center := center_of(region_id) + Vector2(0, radius * drop)
	var half := Vector2.ONE * radius * PREDATOR_BADGE
	return Rect2(center - half, half * 2.0)


## The hex under a point on the board, or -1 between and outside the hexes.
func region_at(point: Vector2) -> int:
	var radius := _radius()
	for region: Dictionary in _regions:
		if point.distance_to(center_of(region["id"])) <= radius * 0.9:
			return region["id"]
	return -1


func center_of(region_id: int) -> Vector2:
	var radius := _radius()
	var width := sqrt(3.0) * radius
	var column := region_id % RegionMap.columns
	var row := floori(region_id / float(RegionMap.columns))
	var left := (size.x - width_in_hexes() * width) / 2.0
	# At the top, not centered: the story strip below takes room from the board when it
	# shows, and the hexes must not move under the player's finger.
	return Vector2(left + width * (column + 0.5 + (row % 2) * 0.5), radius * (1.0 + row * 1.5))


## The box around the hex, on the board.
func hex_rect(region_id: int) -> Rect2:
	var radius := _radius()
	var half := Vector2(sqrt(3.0) * radius / 2.0, radius)
	return Rect2(center_of(region_id) - half, half * 2.0)


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	var region_id := region_at(press.position)
	if region_id >= 0:
		region_tapped.emit(region_id)
		accept_event()


func _draw() -> void:
	var radius := _radius()
	var font := get_theme_default_font()
	for region: Dictionary in _regions:
		var id: int = region["id"]
		var center := center_of(id)
		var outline := corners(center, radius)
		_draw_tints(self, id, outline)
		for side: int in border_sides(id):
			draw_line(outline[side], outline[side + 1], EDGE_COLOR, EDGE_WIDTH)
		_draw_outlines(self, id, radius)
		_draw_marks(self, id, radius, font)


func _draw_outlines(canvas: CanvasItem, id: int, radius: float) -> void:
	var center := center_of(id)
	# Inside the lit outline, so a warned hex can still show as lit.
	if warned.has(id):
		var inset := radius - OUTLINE_WIDTH * 2.0
		canvas.draw_polyline(corners(center, inset), WARNING_COLOR, OUTLINE_WIDTH)
	if lit.has(id):
		canvas.draw_polyline(corners(center, radius - OUTLINE_WIDTH), LIT_COLOR, OUTLINE_WIDTH)
	if _flashed.has(id) and fight_glow > 0.0:
		var glow := Color(FIGHT_COLOR, fight_glow)
		canvas.draw_polyline(corners(center, radius - OUTLINE_WIDTH), glow, OUTLINE_WIDTH)


func _draw_tints(canvas: CanvasItem, id: int, outline: PackedVector2Array) -> void:
	if closed.has(id):
		canvas.draw_colored_polygon(outline.slice(0, 6), CLOSED_COLOR)
	if struck.has(id):
		canvas.draw_colored_polygon(outline.slice(0, 6), STRUCK_COLOR)


func _draw_marks(canvas: CanvasItem, id: int, radius: float, font: Font) -> void:
	if predators.has(id):
		_draw_predators(canvas, id, font)
	_draw_population(canvas, id, radius, font)
	# Over the circle, so a full population cannot hide where a fight happened.
	if fought.has(id):
		canvas.draw_texture_rect(FIGHT_ICON, fight_rect(id), false, FIGHT_COLOR)
	if sparks.has(id):
		var pulse := (1.0 - cos(TAU * _pulse_time / SPARK_PULSE_SECONDS)) / 2.0
		draw_spark(canvas, spark_rect(id), pulse)
	if shrinking.has(id):
		draw_shrink(canvas, shrink_rect(id))


func _draw_lift_shadow() -> void:
	var shadow := lift_shadow_color()
	for shape: PackedVector2Array in lift_shadow_shapes():
		_lifted.draw_colored_polygon(shape, shadow)


## The lifted hex's soft shadow: LIFT_SHADOW_LAYERS hexes, the widest first and the last
## as big as the lifted hex, so the overlaps darken toward the middle. None when nothing
## is lifted.
func lift_shadow_shapes() -> Array[PackedVector2Array]:
	var shapes: Array[PackedVector2Array] = []
	var id := lifted_region()
	if id < 0:
		return shapes
	var center := center_of(id) + LIFT_SHADOW_OFFSET
	for layer: int in range(LIFT_SHADOW_LAYERS - 1, -1, -1):
		var grow := lifted_scale() * (1.0 + LIFT_SHADOW_SPREAD * layer)
		shapes.append(corners(center, _radius() * grow).slice(0, 6))
	return shapes


## The color of one shadow layer: an equal share of LIFT_SHADOW_COLOR's alpha, faded in
## as the hex lifts.
func lift_shadow_color() -> Color:
	var alpha := LIFT_SHADOW_COLOR.a / LIFT_SHADOW_LAYERS * clampf(lift, 0.0, 1.0)
	return Color(LIFT_SHADOW_COLOR, alpha)


## The lifted hex's biome, as _draw_fills draws it, grown by lift_transform(). The shader
## lays out the pattern before the transform, so the texture grows with the hex and stands
## apart from neighbours of the same biome. It covers the hex, its outlines and its marks
## on the board, so _draw_lifted_marks draws them again.
func _draw_lifted_fill() -> void:
	var id := lifted_region()
	if id < 0:
		return
	_lifted_fill.draw_set_transform_matrix(lift_transform())
	var shape := corners(center_of(id), _radius()).slice(0, 6)
	_draw_fill(_lifted_fill, shape, _biomes.get(id, ""))


## The lifted hex's tints, edge, outlines and marks, grown with it. The edge goes all
## around, so the hex stands out on a neighbour of its own biome.
func _draw_lifted_marks() -> void:
	var id := lifted_region()
	if id < 0:
		return
	var radius := _radius()
	var outline := corners(center_of(id), radius)
	_lifted_marks.draw_set_transform_matrix(lift_transform())
	_draw_tints(_lifted_marks, id, outline)
	_lifted_marks.draw_polyline(outline, EDGE_COLOR, EDGE_WIDTH)
	_draw_outlines(_lifted_marks, id, radius)
	_draw_marks(_lifted_marks, id, radius, get_theme_default_font())


## Redraws the board and the lifted hex, which shows the board's marks too.
func _redraw() -> void:
	queue_redraw()
	_redraw_lifted()


func _redraw_lifted() -> void:
	_lifted.queue_redraw()
	_lifted_fill.queue_redraw()
	_lifted_marks.queue_redraw()


## Each fill carries its biome's index in BIOME_COLORS as UV.x, which picks its pattern
## in the shader.
func _draw_fills() -> void:
	var radius := _radius()
	for region: Dictionary in _regions:
		var shape := corners(center_of(region["id"]), radius).slice(0, 6)
		_draw_fill(_fills, shape, region["biome"])


static func _draw_fill(canvas: CanvasItem, shape: PackedVector2Array, biome: String) -> void:
	var index := BIOME_COLORS.keys().find(biome)
	if index < 0:
		index = UNKNOWN_BIOME_INDEX
	var uv := PackedVector2Array()
	uv.resize(shape.size())
	uv.fill(Vector2(index, 0))
	var color: Color = BIOME_COLORS.get(biome, UNKNOWN_BIOME_COLOR)
	canvas.draw_polygon(shape, PackedColorArray([color]), uv)


## The species' circle and number on the hex, those of the rival that holds it, or both
## side by side in a shared region. The numbers go on last, so no circle hides one.
func _draw_population(canvas: CanvasItem, region_id: int, radius: float, font: Font) -> void:
	var population := _drawn_population(region_id)
	var has_species := population >= 0.5
	var species_at := population_center(region_id)
	var shrink := SHARED_SCALE if is_shared(region_id) else 1.0
	if has_species:
		var species_circle := _circle_radius(radius, population) * shrink
		canvas.draw_circle(species_at, species_circle, POPULATION_COLOR)
	if rivals.has(region_id):
		var rival: Dictionary = rivals[region_id]
		var rival_at := rival_center(region_id)
		var circle := _circle_radius(radius, rival["size"]) * shrink
		canvas.draw_circle(rival_at, circle, RIVAL_COLORS[rival["rival"] % RIVAL_COLORS.size()])
		canvas.draw_arc(rival_at, circle, 0.0, TAU, 24, RIVAL_EDGE_COLOR, EDGE_WIDTH)
		_draw_number(canvas, font, rival_at, rival["size"])
	if has_species:
		_draw_number(canvas, font, species_at, roundi(population))


## Whether the species and a rival both live in the region, as drawn now.
func is_shared(region_id: int) -> bool:
	return rivals.has(region_id) and _drawn_population(region_id) >= 0.5


## The center of the species' circle: the hex center, or its left side in a shared region.
func population_center(region_id: int) -> Vector2:
	var side := -SHARED_SHIFT * _radius() if is_shared(region_id) else 0.0
	return center_of(region_id) + Vector2(side, 0)


## The center of the rival's circle: the hex center, or its right side in a shared region.
func rival_center(region_id: int) -> Vector2:
	var side := SHARED_SHIFT * _radius() if is_shared(region_id) else 0.0
	return center_of(region_id) + Vector2(side, 0)


func _drawn_population(region_id: int) -> float:
	return lerpf(_from.get(region_id, 0), _to.get(region_id, 0), blend)


func _circle_radius(radius: float, population: float) -> float:
	return radius * MAX_CIRCLE * sqrt(population / float(GameState.MAX_POPULATION))


## A number of individuals as the map shows it: plain below 1,000, then thousands with
## one decimal below 10,000, such as "8.2k" or "3k", then whole thousands, such as "10k".
## Rounded down, so a full region never shows more than it holds.
static func short_number(number: int) -> String:
	if number < 1000:
		return str(number)
	if number < 10000:
		var tenths := floori(number / 100.0)
		var whole := floori(tenths / 10.0)
		var decimal := tenths % 10
		return "%dk" % whole if decimal == 0 else "%d.%dk" % [whole, decimal]
	return "%dk" % floori(number / 1000.0)


static func _draw_number(canvas: CanvasItem, font: Font, center: Vector2, number: int) -> void:
	var text := short_number(number)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE)
	var baseline := center + Vector2(-text_size.x / 2.0, text_size.y / 4.0)
	canvas.draw_string(
		font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, NUMBER_COLOR
	)


func _draw_predators(canvas: CanvasItem, region_id: int, font: Font) -> void:
	var badge := predator_rect(region_id)
	canvas.draw_rect(badge, PREDATOR_COLOR)
	var text := str(predators[region_id])
	var size_of := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PREDATOR_NUMBER_SIZE)
	var baseline := badge.get_center() + Vector2(-size_of.x / 2.0, size_of.y / 4.0)
	canvas.draw_string(
		font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, PREDATOR_NUMBER_SIZE, NUMBER_COLOR
	)


## Region id → the population the board draws now, mid-animation as well.
func drawn_populations() -> Dictionary:
	var drawn := {}
	for id: int in _to.keys() + _from.keys():
		drawn[id] = lerpf(_from.get(id, 0), _to.get(id, 0), blend)
	return drawn


## The hex radius, center to corner, that fits the board's size.
func _radius() -> float:
	return minf(size.x / (width_in_hexes() * sqrt(3.0)), size.y / _height_in_radii())


## The board is half a hex wider than its columns, because odd rows sit half a hex right.
static func width_in_hexes() -> float:
	return RegionMap.columns + 0.5


## Rows overlap by a quarter of a hex height: each row takes 1.5 radii, plus half a radius.
static func _height_in_radii() -> float:
	return RegionMap.rows * 1.5 + 0.5


## Pointy-top corners, closed back to the first one for an outline.
static func corners(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner: int in 7:
		var angle := deg_to_rad(60.0 * corner - 90.0)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
