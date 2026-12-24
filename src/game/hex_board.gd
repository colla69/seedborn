# gdlint: disable=max-public-methods,max-file-lines
# The map screen and its panels ask the board about every mark it draws, and MARKS, which
# the Map guide reads, lives here by the project's rule.
## Draws the region map as hexes in their biome colors, each population as a circle and a
## number, each rival's population the same way in the rival's color, and reports which hex
## the player taps. It only draws: the game state lives in the map screen.
##
## The player pinches to zoom and drags to pan. The map wraps east to west, and past a pole
## it goes on down the far side of the planet, drawn upside down (flipped). Far out, the
## board draws only biome colours, dots for the species and the rivals, and event marks.
## The land, the fills and the far dots are drawn once in hex radii around an anchor, over
## the board and a margin, and a pan or a zoom only moves and scales them. The marks keep
## their sizes in px: a pan moves them, and a zoom step draws them again. See _cover().
##
##   board.setup(game.region_map, game.world_seed, game.planet)
##   board.show_populations(game.populations, true)
##   board.focus(game.start_region)
extends Control

signal region_tapped(region_id: int)

const RegionMap := preload("res://src/world/region_map.gd")
const GameState := preload("res://src/game/game_state.gd")
const Split := preload("res://src/game/split.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const BIOME_TILES := preload("res://src/render/biome_tiles.gdshader")
const BorderStrip := preload("res://src/render/border_strip.gd")
const BiomePalettes := preload("res://src/render/biome_palettes.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const HexProps := preload("res://src/render/hex_props.gd")
const HexArt := preload("res://src/render/hex_art.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

## Each biome's base tone, the middle of its palette in BiomePalettes: the land zoomed out,
## the legend and the globe show it.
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
## Outlines the hex the species heads for.
const HEADING_COLOR := Color("ffe14d")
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
## The width of the line around a coming event's area, in hex radii, close up and far out.
const WARNING_WIDTH := 0.12
const FAR_WARNING_WIDTH := 0.2
## The Map guide's swatch for an event's weather: the sand of a Dust Storm.
const WEATHER_SWATCH_COLOR := Color(0.85, 0.68, 0.42, 0.7)
## Darkens a hex the species may not enter yet.
const CLOSED_COLOR := Color(0, 0, 0, 0.55)
## Darkens a hex the species can get to but not live in yet, lighter than a closed one.
const HARSH_COLOR := Color(0, 0, 0, 0.25)
## Outlines a hex where a fight with a rival has just ended, and fades. The fight's icon
## stays on the hex in this color until the next stretch of time starts.
const FIGHT_COLOR := Color("ff2d2d")
const FIGHT_ICON := preload("res://assets/icons/fight.svg")
## How long a fight's outline stays at full strength, then how long it takes to fade.
const FIGHT_HOLD_SECONDS := 1.0
const FIGHT_FADE_SECONDS := 1.0
const EDGE_COLOR := Color(0, 0, 0, 0.4)
## The species' badge: the app's background, nearly opaque, in a foam ring.
const POPULATION_COLOR := Color(PlanetPalette.DEFAULT["background"], 0.88)
const POPULATION_RING: Color = PlanetPalette.DEFAULT["foam"]
const NUMBER_COLOR := Color.WHITE
## Around each number: a small circle is narrower than its number, which then lies on the
## bare ground, and white alone vanishes on ice and on a bright rival.
const NUMBER_OUTLINE_COLOR: Color = PlanetPalette.DEFAULT["background"]
## The outline's size as a share of the number's font size.
const NUMBER_OUTLINE := 0.3
## Each rival's circles, by its index in the game's rivals. Bright, so none hides on a biome.
const RIVAL_COLORS: Array[Color] = [Color("ff4fa3"), Color("9b5cff"), Color("00e5ff")]
## The ring around a rival's circle.
const RIVAL_EDGE_COLOR: Color = PlanetPalette.DEFAULT["background"]
## Kin's circles, every kin alike: a lighter tint of the species' own dark circle, since
## kin are a line of the species that went its own way.
const KIN_COLOR := Color("a3a9b3")
const OUTLINE_WIDTH := 6.0
const EDGE_WIDTH := 2.0
const NUMBER_SIZE := 26
## The fight icon: a square box at the bottom of the hex. Its half size and its center's
## drop below the hex center, as shares of the hex radius.
const FIGHT_ICON_SIZE := 0.22
const FIGHT_ICON_DROP := 0.6
## A spark to collect: a glowing star at the top right of the hex, clear of the number
## and a rival's circle. Its glow pulses once every SPARK_PULSE_SECONDS.
const SPARK_COLOR := Color("fff6c2")
const SPARK_GLOW_COLOR := Color("ffd23f")
## The spark's center right of and above the hex center, and its half size, as shares of
## the hex radius.
const SPARK_OFFSET := Vector2(0.5, -0.42)
const SPARK_SIZE := 0.2
const SPARK_PULSE_SECONDS := 1.2
## A shrinking region: a down-pointing triangle at the bottom left of the hex, the spark's
## place mirrored, so it covers neither the fight icon nor the spark.
const SHRINK_COLOR := Color("ff5a4f")
const SHRINK_OFFSET := Vector2(-0.5, 0.42)
const SHRINK_SIZE := 0.16
## Far out, a dot shows where the species lives, and a dot in the rival's color where a
## rival lives, as shares of the hex radius.
const SPECIES_DOT_COLOR := Color("ffffff")
const DOT_SIZE := 0.5
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const MapGestures := preload("res://src/game/map_gestures.gd")
## After these, the release of a finger down now may never reach the board.
const RELEASE_LOST_NOTIFICATIONS: Array[int] = [
	NOTIFICATION_EXIT_TREE,
	NOTIFICATION_APPLICATION_FOCUS_OUT,
	NOTIFICATION_APPLICATION_PAUSED,
	NOTIFICATION_PAUSED,
]
## Map side → the side it is drawn as: on a copy of the map the right way up, and on one
## upside down past a pole. See drawn_side().
const SIDE_TURNS: Array[Array] = [[0, 1, 2, 3, 4, 5], MapPlane.MIRRORED_SIDES]
## Every mark _draw puts on a hex, in the order the Map guide lists them. The Map guide
## builds one row from each, so a mark added to _draw belongs here too, or the guide
## cannot explain it. swatch holds the LegendPanel.Swatch fields that draw the mark on a
## plain hex. A mark with per_rival gets one row per rival, in that rival's color.
const MARKS: Array[Dictionary] = [
	{
		"id": "Heading",
		"title": "Heading",
		"line": "Your species leans toward this hex as it spreads. Tap a free hex, then Head here.",
		"swatch": {"outline": HEADING_COLOR},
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
		"line": "An event will strike inside this line soon.",
		"swatch": {"inset": WARNING_COLOR},
	},
	{
		"id": "Struck",
		"title": "Event",
		"line": "Its weather lies over the land that an event strikes now.",
		"swatch": {"tint": WEATHER_SWATCH_COLOR}
	},
	{
		"id": "Closed",
		"title": "Closed",
		"line": "Your species needs a new trait to enter.",
		"swatch": {"tint": CLOSED_COLOR},
	},
	{
		"id": "Harsh",
		"title": "Too harsh",
		"line": "Your species can get here, but needs a trait or an answer to live here.",
		"swatch": {"tint": HARSH_COLOR},
		"three_trees": true,
	},
	{
		"id": "Population",
		"title": "Population",
		"line": "How many of your species live here.",
		"swatch": {"circle": POPULATION_COLOR, "circle_edge": POPULATION_RING},
	},
	{
		"id": "Rival",
		"title": "Rival",
		"line": "A rival species, and how many of them live here.",
		"swatch": {"circle": RIVAL_COLORS[0], "circle_edge": RIVAL_EDGE_COLOR},
		"per_rival": true,
	},
	{
		"id": "Kin",
		"title": "Kin",
		"line":
		"A line of your species that split off, now a rival, and how many of them live here.",
		"swatch": {"circle": KIN_COLOR, "circle_edge": RIVAL_EDGE_COLOR},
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
	{
		"id": "Dot",
		"title": "From far out",
		"line": "Zoomed out, a white dot marks your species, a colored dot a rival.",
		"swatch": {"dot": SPECIES_DOT_COLOR},
	},
	{
		"id": "FindSpecies",
		"title": "Your species",
		"line": "Brings the map back, north up, to where most of your species lives.",
		"swatch": {"find_species": FindSpeciesButton.DOT_COLOR},
	},
]
## The biggest circle, for a full region, as a share of the hex radius.
const MAX_CIRCLE := 0.8
## The step a drawn circle's radius is rounded to, in px, so most circles share one shape.
const CIRCLE_STEP := 0.25
## In a shared region the species' circle moves left and the rival's right by this share
## of the hex radius, and both shrink by SHARED_SCALE. Then neither covers the other's
## number, and even a full circle stays inside the hex, 0.87 radii wide on each side.
const SHARED_SHIFT := 0.42
const SHARED_SCALE := 0.5

## The hex radius in px, center to corner, close in. Far out, the map fills the board's
## width or its height, whichever needs more: min_radius().
const ZOOM_MAX_RADIUS := 70.0
## Around this hex radius the detail fades in: textures, edges, numbers and every mark, over
## the far map's flat colours, dots and event marks. It fades over DETAIL_RADIUS × (1 ±
## DETAIL_BAND), driven by the zoom.
const DETAIL_RADIUS := 28.0
const DETAIL_BAND := 0.2
## The drawn hexes cover the board and this share of its size on each side, so a short pan
## draws nothing.
const COVER_MARGIN := 0.25
## Zoomed in so far that the drawn hexes cover more than this many times the area a new
## cover would, they are drawn again, fewer of them.
const COVER_MAX_AREA := 4.0
## Zoomed out to this many times min_radius(), the map starts to roll up into the planet,
## and at min_radius(), where the zoom ends, it is a ball: see bend().
const BEND_START := 1.6
## While the map is rolled up, the drawn hexes reach this share of the map's width past
## half of it on each side of the anchor. Half a map shows, since near a pole hexes from the
## far side show over it, and half a map more lets the view turn until the anchor jumps a
## whole map width after it: see _view_changed(). A sideways pan then never draws.
const BEND_PAN_REACH := 0.5
## The land draws in tiles with a fixed place on the plane, TILE_COLUMNS hex columns wide
## and TILE_ROWS hex rows high, which the game map's 64 × 40 hexes divide evenly. A new
## cover keeps the tiles it still reaches and draws those it lacks, nearest the board's
## middle first, in at most LAND_FRAME_MSEC of a frame: see _queue_land().
const TILE_COLUMNS := 8
const TILE_ROWS := 4
const TILE_HEIGHT := TILE_ROWS * 1.5
const LAND_FRAME_MSEC := 4.0
const MapBend := preload("res://src/render/map_bend.gd")
const BEND_SHADER := preload("res://src/render/bend.gdshader")
const WeatherLayer := preload("res://src/game/weather_layer.gd")

## From 0 to 1, how far the drawing has moved from the old populations to the new ones.
var blend: float = 1.0:
	set(value):
		blend = value
		_redraw_marks()
		if detail_alpha() < 1.0:
			_dots.queue_redraw()
var selected: int = -1
## The hex the species heads for, or GameState.NO_REGION.
var heading: int = GameState.NO_REGION
## Hexes an upcoming event will hit.
var warned: Array[int] = []
## Hexes an active event hits.
var struck: Array[int] = []
## Hexes no unlocked trait opens yet.
var closed: Array[int] = []
## Hexes the species can get to but not live in yet.
var harsh: Array[int] = []
## Region id → {"rival": index in the game's rivals, "size": int, "color": rival_color()},
## for each region a rival holds.
var rivals: Dictionary = {}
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
		_redraw_marks()
## From 0 to 1, how far the selected hex has lifted. The spring overshoots 1 for a moment.
var lift: float = 1.0:
	set(value):
		lift = value
		_redraw_lifted()
## False while the game is paused: then waves and lava stand still.
var time_flows: bool = true
## The hex radius in px, from min_radius() to ZOOM_MAX_RADIUS.
var zoom_radius: float = ZOOM_MAX_RADIUS
## The part of the board no panel covers, in px on the board, which the map screen keeps up
## to date. focus() and find_species() bring their hex to its middle. Empty: the whole board.
var clear_area := Rect2()
## True while the screen hides the find-species button, such as while a choice waits.
var find_hidden := false:
	set(value):
		find_hidden = value
		_show_find_button()
## Region id → how often its art was built (see _art_of()). Only a change of biome builds
## it again.
var art_builds: Dictionary = {}

var _fight_tween: Tween
## Mark colour → the same in the planet's palette, filled by _mark_color.
var _tinted: Dictionary = {}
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
## Biome id → the flat fill the planet gives it, the middle tone of its palette.
var _biome_colors: Dictionary = BIOME_COLORS
## The seed the borders wobble by.
var _world_seed: int = 0
## The planet and its palettes, which pick and colour the props. No props without a planet.
var _planet: RefCounted = null
var _palettes: Dictionary = {}
## Region id → its HexArt, built in hex radii so a zoom or a pan only draws it: see _art_of().
var _art: Dictionary = {}
## The hex fills, drawn behind the board with the biome shader, so the board's overlays,
## lines and marks stay above the texture. In hex radii around _anchor.
var _fills := Node2D.new()
## The far map's dots and event marks, in hex radii around _anchor, at 1 - detail_alpha().
var _dots := Node2D.new()
## The selected hex, lifted above the board in three layers: _lifted draws the shadow,
## its child _lifted_fill the biome fill with the shader, in hex radii, and its child
## _lifted_marks the hex's marks. The shadow and the marks get no shader, which would put
## a biome's pattern on them.
var _lifted := Node2D.new()
var _lifted_fill := Node2D.new()
var _lifted_marks := Node2D.new()
## The lifted hex's spark, above _lifted_marks, so the pulse redraws only the spark.
var _lifted_sparks := Node2D.new()
## warned and closed as sets, region id → true, for the look-ups while drawing.
var _warned_set: Dictionary = {}
var _closed_set: Dictionary = {}
var _harsh_set: Dictionary = {}
## visible_hexes() and the view, zoom and size it was worked out for. setup() clears it.
var _visible: Array[Dictionary] = []
var _visible_for: Array = []
## Seconds the sparks have pulsed.
var _pulse_time: float = 0.0
## The point of the plane, in hex radii, at the middle of the board's top edge. Anchored
## at the top, so the hexes stay under the finger when the story strip takes room below.
## The map itself is sheet 0 of the plane; past each pole lie its mirror images (see
## MapPlane).
var _view := Vector2.ZERO
## A hex focus() could not center yet, since the board had no size: it does on resize.
var _pending_focus: int = -1
## The point of the plane, in hex radii, that every layer is drawn around: the board's
## center when _cover() last ran. A wrap of _view.x moves it by the map's width too.
var _anchor := Vector2.ZERO
## The part of the plane, around _anchor, that the drawn hexes cover.
var _covered := Rect2()
## Each hex drawn around _anchor: {"id": region id, "at": its center less _anchor, "turn":
## its SIDE_TURNS index}.
var _drawn: Array[Dictionary] = []
## Region id → its hexes of _drawn, so a layer goes only to the regions it shows something on.
var _copies: Dictionary = {}
## The zoom the marks were drawn at: they keep their sizes in px, so a zoom step draws them
## again.
var _marks_zoom: float = 0.0
## The heading outline, over the far map's dots, at detail_alpha(), in px around _anchor.
## Over it its children, from the back: _warnings, the line around each coming event's area,
## in hex radii; _marks, the fight outlines, populations, fight icons and shrink marks, which
## the clock redraws on every frame; and _sparks, the sparks.
var _detail := Node2D.new()
## The land in tiles, at detail_alpha() like _detail, under the weather: each tile's
## borders in _land_borders, behind every tile's props in _land_props, so no border covers a
## prop that reaches over a tile's edge.
var _land := Node2D.new()
var _land_borders := Node2D.new()
var _land_props := Node2D.new()
## The part of the plane whose hex centers the cover draws: see _cover().
var _cover_area := Rect2()
## The tiles drawn now, by _tile_key(). Each is {"key": its key, "area": the part of the
## plane its hex centers lie in, "hexes": {"id": region id, "at": its center less the
## area's position, "turn": its SIDE_TURNS index}, "nodes": its border and props node}.
var _land_tiles: Dictionary = {}
## The tiles the cover lacks, not drawn yet, nearest the board's middle first.
var _land_waiting: Array[Dictionary] = []
## The frame that _draw_waiting_land() last drew in, the tiles it drew in it and the time
## that took, in µs.
var _land_frame: int = -1
var _land_frame_tiles: int = 0
var _land_frame_usec: int = 0
## A tile node → the canvas item that holds its art: see _show_tile().
var _tile_items: Dictionary = {}
## How many times the art of a tile was built: twice for each tile, borders and props.
var _tile_builds: int = 0
## The tints of closed hexes, in hex radii, at detail_alpha() like _detail.
var _tints := Node2D.new()
## The weather of the planet events, over the land and under the dots and marks.
var _weather := WeatherLayer.new()
var _warnings := Node2D.new()
var _marks := Node2D.new()
var _sparks := Node2D.new()
var _gestures := MapGestures.new()
var _find_species: Button = FindSpeciesButton.new()
## The glide find_species() starts. A drag or pinch stops it where it is.
var _glide: Tween
## The biome shader of the fills and the lifted fill, so the seed's offsets and the flow
## time reach both.
var _tile_material := ShaderMaterial.new()
## The bend shader of every other layer, set only while the map rolls up, so a flat map
## draws as it always did.
var _bend_material := ShaderMaterial.new()
## The bend now, as the shaders draw it, in px on the board.
var _bend := MapBend.new()
## Whether the drawn hexes are the whole upright map, for the bend: see _cover().
var _covered_bent := false


func _init() -> void:
	_fills.show_behind_parent = true
	_tile_material.shader = BIOME_TILES
	_fills.material = _tile_material
	_fills.draw.connect(_draw_fills)
	add_child(_fills)
	for part: Node2D in [_land_borders, _land_props]:
		part.use_parent_material = true
		_land.add_child(part)
	add_child(_land)
	_tints.draw.connect(_draw_tints_layer)
	add_child(_tints)
	add_child(_weather)
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	_detail.draw.connect(_draw_detail)
	_warnings.draw.connect(_draw_warnings_layer)
	_marks.draw.connect(_draw_marks_layer)
	_sparks.draw.connect(_draw_sparks)
	_detail.add_child(_warnings)
	_detail.add_child(_marks)
	_detail.add_child(_sparks)
	_lifted_fill.material = _tile_material
	_bend_material.shader = BEND_SHADER
	var in_detail: Array[Node2D] = [_warnings, _marks, _sparks]
	for layer: Node2D in in_detail + [_lifted_marks, _lifted_sparks]:
		layer.use_parent_material = true
	set_notify_transform(true)
	_lifted.draw.connect(_draw_lift_shadow)
	_lifted_fill.draw.connect(_draw_lifted_fill)
	_lifted_marks.draw.connect(_draw_lifted_marks)
	_lifted_sparks.draw.connect(_draw_lifted_spark)
	_lifted.add_child(_lifted_fill)
	_lifted.add_child(_lifted_marks)
	_lifted.add_child(_lifted_sparks)
	add_child(_detail)
	add_child(_lifted)
	_gestures.panned.connect(pan)
	_gestures.zoomed.connect(zoom_by)
	_gestures.tapped.connect(_tap)
	_find_species.visible = false
	_find_species.pressed.connect(find_species)
	add_child(_find_species)
	clip_contents = true
	resized.connect(_on_resized)


## Without a planet, the board shows the water planet's base colours.
func setup(region_map: RefCounted, world_seed: int, planet: RefCounted = null) -> void:
	_regions = region_map.regions
	_visible_for = []
	_world_seed = world_seed
	_planet = planet
	_art = {}
	art_builds = {}
	_biomes = {}
	for region: Dictionary in _regions:
		_biomes[region["id"]] = region["biome"]
	var palettes: Dictionary = BiomePalettes.PALETTES
	_biome_colors = BIOME_COLORS
	if planet != null:
		palettes = PlanetPalettes.for_planet(planet)
		_biome_colors = PlanetPalettes.base_colors(planet)
	_palettes = palettes
	_tiles().set_shader_parameter("biome_offsets", biome_offsets(world_seed))
	_tiles().set_shader_parameter(
		"palettes", BiomePalettes.shader_tones(BIOME_COLORS.keys(), palettes)
	)
	_update_bend()
	_drop_land()
	_redraw()
	_place_layers()
	_show_detail()


## Brings the hex to the middle of clear_area, at the zoom and turn it has now: its copy
## nearest the board's center.
func focus(region_id: int) -> void:
	if size.y <= 0.0:
		_pending_focus = region_id
		return
	_pending_focus = -1
	_clear_on(_nearest_copy(region_id))


## Puts the find-species button with its bottom right corner at corner, in px on the board.
func place_find_button(corner: Vector2) -> void:
	_find_species.place_at_bottom_right(corner)


## The middle of clear_area, or of the board while clear_area is empty.
func clear_middle() -> Vector2:
	if clear_area.has_area():
		return clear_area.get_center()
	return size / 2.0


## Glides the view, north up, to the region where most of the species lives, close enough
## to show the numbers. The selection stays.
func find_species() -> void:
	# The roll pans, and a pan would stop the glide.
	_gestures.stop_roll()
	var home := FindSpeciesButton.home_of(_to)
	if home < 0:
		return
	var middle := _to_plane(clear_middle())
	var start := MapPlane.from_sheet(MapPlane.sheet_of(middle.y), middle)
	# The copy on the map itself, north up, the nearest east or west.
	var end := MapPlane.hex_center(home)
	end.x += roundf((start.x - end.x) / MapPlane.map_width()) * MapPlane.map_width()
	var radius := minf(maxf(zoom_radius, DETAIL_RADIUS * 1.5), ZOOM_MAX_RADIUS)
	_stop_glide()
	if not is_inside_tree():
		_glide_step(1.0, start, end, zoom_radius, radius)
		return
	_glide = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_glide.tween_method(
		_glide_step.bind(start, end, zoom_radius, radius), 0.0, 1.0, FindSpeciesButton.GLIDE_SECONDS
	)


## From 0 to 1, how far the map has rolled up into the planet: 0 from BEND_START times
## min_radius() in, 1 at min_radius(), where the zoom ends and the map is a ball. A map
## past a pole rolls up the same way, upside down. A map too small to fill the board far
## out, whose zoom range is shorter than the bend's, stays flat.
func bend() -> float:
	var low := min_radius()
	if low <= 0.0 or low * BEND_START > ZOOM_MAX_RADIUS:
		return 0.0
	return 1.0 - smoothstep(low, low * BEND_START, zoom_radius)


## True when the board's center lies on a copy of the map past a pole, which shows the
## planet's far side upside down.
func is_flipped() -> bool:
	return MapPlane.sheet_of(view_center().y) % 2 != 0


## At or above DETAIL_RADIUS, where the lifted hex switches to its detail.
func detailed() -> bool:
	return zoom_radius >= DETAIL_RADIUS


## How strongly the detail shows: 0 below the band, 1 above it, in between inside it.
func detail_alpha() -> float:
	var low := DETAIL_RADIUS * (1.0 - DETAIL_BAND)
	var high := DETAIL_RADIUS * (1.0 + DETAIL_BAND)
	return clampf((zoom_radius - low) / (high - low), 0.0, 1.0)


## The far zoom: the map fills the board's width or its height, whichever needs the bigger
## hexes, so the board never shows the planet more than once across or down. Never above
## ZOOM_MAX_RADIUS.
func min_radius() -> float:
	var fit := maxf(size.x / MapPlane.map_width(), size.y / MapPlane.sheet_height())
	return minf(fit, ZOOM_MAX_RADIUS)


## Zooms to radius, as far as the zoom range lets it, with the point under at staying. The
## more the map has rolled up, the more the board's middle stays instead.
func zoom_to(radius: float, at: Vector2) -> void:
	var sheet := MapPlane.sheet_of(view_center().y)
	var still := at.lerp(size / 2.0, bend())
	var held := _to_plane(still)
	zoom_radius = clampf(radius, min_radius(), ZOOM_MAX_RADIUS)
	_view = held - Vector2(still.x - size.x / 2.0, still.y) / zoom_radius
	_hold_off_poles(sheet)
	_view_changed()


## Moves the map by shift px on the board, as a finger drags it.
func pan(shift: Vector2) -> void:
	_stop_glide()
	var sheet := MapPlane.sheet_of(view_center().y)
	_view -= shift / zoom_radius
	_hold_off_poles(sheet)
	_view_changed()


## While the map rolls up, the board's middle stays on sheet, the copy of the map it was
## on, upright or upside down: a pan stops at the pole.
func _hold_off_poles(sheet: int) -> void:
	if bend() <= 0.0:
		return
	var top := _sheet_top(sheet)
	var inside := 0.001
	var middle := view_center()
	var held := clampf(middle.y, top + inside, top + MapPlane.sheet_height() - inside)
	_view.y += held - middle.y


## The plane y, in hex radii, of the pole at the top of sheet.
static func _sheet_top(sheet: int) -> float:
	return MapPlane.POLE_Y + sheet * MapPlane.sheet_height()


## The point of the plane, in hex radii, at the board's center.
func view_center() -> Vector2:
	return _view + Vector2(0, size.y / 2.0 / zoom_radius)


## Each hex drawn now: {"id": region id, "center": its center on the board}. A hex shows
## once for each copy of the map on the board, which only happens far out. Kept until the
## view, the zoom, the size or the map changes: callers must not change it.
func visible_hexes() -> Array[Dictionary]:
	var view := [_view, zoom_radius, size]
	if view != _visible_for:
		_visible = _hexes_on_board()
		_visible_for = view
	return _visible


func _hexes_on_board() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	if _regions.is_empty() or size.x <= 0.0 or size.y <= 0.0:
		return shown
	for hex: Dictionary in MapPlane.hexes_in(_plane_on_board()):
		shown.append({"id": hex["id"], "center": _to_board(hex["center"])})
	return shown


## The part of the plane where the centers of the hexes that reach onto the board lie: each
## one whose box overlaps the board, even in part.
func _plane_on_board() -> Rect2:
	var reach := Vector2(MapPlane.SQRT3 / 2.0, 1.0) * zoom_radius
	var area := Rect2(-reach, size + reach * 2.0).grow(-0.01)
	var top_left := _to_plane(area.position)
	return Rect2(top_left, _to_plane(area.end) - top_left)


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
	for side: int in MapPlane.SIDE_NEIGHBOURS.size():
		var across := MapPlane.neighbour_across(region_id, side)
		if across < 0:
			sides.append(side)
		elif across > region_id and _biomes.get(across) != _biomes.get(region_id):
			sides.append(side)
	return sides


## The side of the hex's copy drawn at center on the board that faces the map's side. A
## copy on a mirrored sheet is upside down, so its north-east side faces the map's
## south-east neighbour.
func drawn_side(side: int, center: Vector2) -> int:
	return side_turn(center)[side]


## The SIDE_TURNS of the hex's copy drawn at center on the board.
func side_turn(center: Vector2) -> Array:
	return SIDE_TURNS[_turn_index(center)]


func _turn_index(center: Vector2) -> int:
	return posmod(MapPlane.sheet_of(_to_plane(center).y), 2)


func _process(delta: float) -> void:
	_gestures.advance(delta)
	if time_flows:
		_flow_time += delta
		_tiles().set_shader_parameter("flow_time", _flow_time)
		_weather.advance(delta)
	if sparks.is_empty():
		return
	_pulse_time += delta
	if is_visible_in_tree() and detail_alpha() > 0.0:
		_redraw_sparks()


## With animate, the circles and numbers move from what is drawn now to the new values.
func show_populations(populations: Dictionary, animate: bool) -> void:
	_from = drawn_populations()
	_to = populations.duplicate()
	_show_find_button()
	if _tween != null:
		_tween.kill()
	if animate and is_inside_tree():
		blend = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "blend", 1.0, 0.5)
	else:
		blend = 1.0


## A newly selected hex lifts with a short spring.
func show_selection(selected_id: int) -> void:
	var newly := selected_id >= 0 and selected_id != selected
	selected = selected_id
	_redraw_lifted()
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


func show_heading(region_id: int) -> void:
	if region_id == heading:
		return
	heading = region_id
	_redraw_detail()


## The hex the lifted layer draws, or -1 when nothing is selected.
func lifted_region() -> int:
	return selected


## How much bigger the lifted hex is drawn than the others, now.
func lifted_scale() -> float:
	return lerpf(1.0, LIFT_SCALE, lift)


## Grows the flat board, before the bend, around the lifted hex's center by lifted_scale().
func lift_transform() -> Transform2D:
	var grow := lifted_scale()
	var center := _flat_center(lifted_region())
	return Transform2D(0.0, Vector2(grow, grow), 0.0, center * (1.0 - grow))


## The board keeps copies, so a caller may change its arrays afterwards.
func show_events(warned_ids: Array[int], struck_ids: Array[int]) -> void:
	if warned_ids == warned and struck_ids == struck:
		return
	warned = warned_ids.duplicate()
	struck = struck_ids.duplicate()
	_warned_set = _as_set(warned)
	_dots.queue_redraw()
	_warnings.queue_redraw()
	_lifted_marks.queue_redraw()


## Shows each event as its weather. Each entry is {"key": the event id and its start turn,
## such as "quake@12", "event_id", "regions", "global": whether it hits the whole planet,
## "striking": whether it strikes now or is only announced}. An event that left the list
## drifts off. See BoardMarks.weather().
func show_weather(events: Array[Dictionary]) -> void:
	_weather.show_events(events)


func show_closed(closed_ids: Array[int]) -> void:
	if closed_ids == closed:
		return
	closed = closed_ids.duplicate()
	_closed_set = _as_set(closed)
	_tints.queue_redraw()
	_lifted_marks.queue_redraw()


func show_harsh(harsh_ids: Array[int]) -> void:
	if harsh_ids == harsh:
		return
	harsh = harsh_ids.duplicate()
	_harsh_set = _as_set(harsh)
	_tints.queue_redraw()
	_lifted_marks.queue_redraw()


static func _as_set(ids: Array[int]) -> Dictionary:
	var ids_set := {}
	for id: int in ids:
		ids_set[id] = true
	return ids_set


## game_rivals as GameState.rivals holds them.
func show_rivals(game_rivals: Array[Dictionary]) -> void:
	var shown := {}
	for index: int in game_rivals.size():
		var held: Dictionary = game_rivals[index]["populations"]
		var color := rival_color(game_rivals, index)
		for region_id: int in held:
			shown[region_id] = {"rival": index, "size": held[region_id], "color": color}
	if shown == rivals:
		return
	rivals = shown
	_dots.queue_redraw()
	_redraw_marks()


## The circles' color of the rival at index of game_rivals: KIN_COLOR for kin, else its
## color of RIVAL_COLORS.
static func rival_color(game_rivals: Array[Dictionary], index: int) -> Color:
	if Split.is_kin(game_rivals[index]):
		return KIN_COLOR
	return RIVAL_COLORS[index % RIVAL_COLORS.size()]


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
	if region_ids == sparks:
		return
	sparks = region_ids.duplicate()
	_redraw_sparks()


## The box around the spark on the hex, on the board.
func spark_rect(region_id: int) -> Rect2:
	return _bent_box(_spark_box(_flat_center(region_id)))


## The box around the spark of the hex at center on the flat board, where the layers draw it
## before the bend.
func _spark_box(center: Vector2) -> Rect2:
	var radius := _radius()
	var half := Vector2.ONE * radius * SPARK_SIZE
	return Rect2(center + SPARK_OFFSET * radius - half, half * 2.0)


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
	if region_ids == shrinking:
		return
	shrinking = region_ids.duplicate()
	_redraw_marks()


## The box around the shrink mark on the hex, on the board.
func shrink_rect(region_id: int) -> Rect2:
	return _bent_box(_shrink_box(_flat_center(region_id)))


## The box around the shrink mark of the hex at center on the flat board.
func _shrink_box(center: Vector2) -> Rect2:
	var radius := _radius()
	var half := Vector2.ONE * radius * SHRINK_SIZE
	return Rect2(center + SHRINK_OFFSET * radius - half, half * 2.0)


## A down-pointing triangle filling the box.
static func draw_shrink(canvas: CanvasItem, box: Rect2) -> void:
	var triangle := PackedVector2Array(
		[box.position, Vector2(box.end.x, box.position.y), Vector2(box.get_center().x, box.end.y)]
	)
	canvas.draw_colored_polygon(triangle, SHRINK_COLOR)


## The box of the fight icon on the hex, on the board, at the bottom of the hex.
func fight_rect(region_id: int) -> Rect2:
	return _bent_box(_badge_box(_flat_center(region_id), FIGHT_ICON_DROP))


## The box of a badge of the hex at center on the flat board. drop is the badge center's
## height below the hex center, as a share of the hex radius.
func _badge_box(center: Vector2, drop: float) -> Rect2:
	var radius := _radius()
	var half := Vector2.ONE * radius * FIGHT_ICON_SIZE
	return Rect2(center + Vector2(0, radius * drop) - half, half * 2.0)


## The box of the flat board moved to where the bend draws its center.
func _bent_box(box: Rect2) -> Rect2:
	return Rect2(_bend.bent(box.get_center()) - box.size / 2.0, box.size)


## The hex under a point on the board, or -1 between the hexes and outside the board.
func region_at(point: Vector2) -> int:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return -1
	if _bend.amount <= 0.0:
		return MapPlane.hex_at(_to_plane(point))
	return _bent_hex_at(point)


## While the map rolls up: the hex drawn facing the player whose center lies nearest the
## point, as far as HIT_DISTANCE of a hex radius. Nothing beside the ball.
func _bent_hex_at(point: Vector2) -> int:
	if _bend.amount >= 1.0 and point.distance_to(_bend.middle) > _bend.scale.x:
		return -1
	var origin := _to_board(_anchor)
	var best := -1
	var best_distance := MapPlane.HIT_DISTANCE * _radius()
	for hex: Dictionary in _drawn:
		var at: Vector2 = hex["at"]
		var flat := origin + at * zoom_radius
		if not _bend.shows(flat):
			continue
		var distance := point.distance_to(_bend.bent(flat))
		if distance <= best_distance:
			best_distance = distance
			best = hex["id"]
	return best


## The hex's center on the board, where it is drawn: of the copy nearest the board's
## center, which may lie off the board, and bent as the map rolls up.
func center_of(region_id: int) -> Vector2:
	return _bend.bent(_flat_center(region_id))


## center_of() on the flat board, where the layers draw the hex before the bend.
func _flat_center(region_id: int) -> Vector2:
	return _to_board(_nearest_copy(region_id))


## The hex's copy nearest the board's center, on the plane. While the map rolls up, the
## copy on the board's own sheet, since the bend draws no other.
func _nearest_copy(region_id: int) -> Vector2:
	var middle := view_center()
	if _bend.amount <= 0.0:
		return MapPlane.nearest_copy(MapPlane.hex_center(region_id), middle)
	var copy := MapPlane.sheet_point(MapPlane.sheet_of(middle.y), MapPlane.hex_center(region_id))
	var width := MapPlane.map_width()
	copy.x += roundf((middle.x - copy.x) / width) * width
	return copy


## A point on the board to a point of the plane, in hex radii.
func _to_plane(point: Vector2) -> Vector2:
	return _view + Vector2(point.x - size.x / 2.0, point.y) / zoom_radius


func _to_board(plane_point: Vector2) -> Vector2:
	var offset := (plane_point - _view) * zoom_radius
	return Vector2(size.x / 2.0 + offset.x, offset.y)


## Puts the point of the plane, in hex radii, in the board's center.
func _center_on(plane_point: Vector2) -> void:
	_view = plane_point - Vector2(0, size.y / 2.0 / zoom_radius)
	_view_changed()


## Puts the point of the plane, in hex radii, in the middle of clear_area.
func _clear_on(plane_point: Vector2) -> void:
	var middle := clear_middle()
	_view = plane_point - Vector2(middle.x - size.x / 2.0, middle.y) / zoom_radius
	_hold_off_poles(MapPlane.sheet_of(plane_point.y))
	_view_changed()


## The find-species button shows while some of the species lives and the screen lets it.
func _show_find_button() -> void:
	_find_species.visible = not find_hidden and FindSpeciesButton.home_of(_to) >= 0


## The plane repeats every map width east and west, so the view stays in one, and the
## anchor moves with it: the wrap draws nothing. While the map is rolled up, the anchor
## also jumps a whole map width toward the board's middle once that is more than half a map
## away: the hexes under the view are then the same hexes one map on, so nothing draws but
## the lifted hex.
## The layers are drawn again only when they no longer fit the board (see _cover_fits()),
## and those in px on a zoom step.
func _view_changed() -> void:
	var width := MapPlane.map_width()
	var wrapped := fposmod(_view.x, width)
	var anchor_x := _anchor.x + wrapped - _view.x
	_view.x = wrapped
	if _covered_bent:
		var off := view_center().x - anchor_x
		if absf(off) > width / 2.0:
			anchor_x += width * signf(off)
			# The lifted hex is drawn at its copy nearest the middle, which the jump moves a
			# map width away. It is one hex, so it draws again.
			_redraw_lifted()
	if anchor_x != _anchor.x:
		_shift_land(anchor_x - _anchor.x)
		_anchor.x = anchor_x
		_tiles().set_shader_parameter("anchor", _anchor)
		_weather.wrap(_anchor)
	_update_bend()
	if not _cover_fits():
		_redraw()
	elif zoom_radius != _marks_zoom:
		_redraw_at_zoom()
	_draw_land_on_board()
	_place_layers()
	_show_detail()


## Works out the bend for the view and hands it to the shaders. Only uniforms change: the
## drawn hexes stay.
func _update_bend() -> void:
	var height := MapPlane.sheet_height()
	_bend.amount = bend()
	_bend.middle = size / 2.0
	_bend.scale = Vector2(MapPlane.map_width() / TAU, height / PI) * zoom_radius
	# A sheet past a pole is the map turned half way round, so it rolls up as the map does,
	# measured from its own top: the ball then shows it upside down.
	var middle_y := view_center().y
	_bend.theta = (middle_y - _sheet_top(MapPlane.sheet_of(middle_y))) / height * PI
	# The shaders work in the canvas's px.
	var to_canvas := get_global_transform()
	var materials: Array[ShaderMaterial] = [_tile_material, _bend_material]
	var uniforms := {
		"bend": _bend.amount,
		"bend_middle": to_canvas * _bend.middle,
		"bend_scale": _bend.scale * to_canvas.get_scale(),
		"bend_theta": _bend.theta,
	}
	for uniform: String in uniforms:
		for material: ShaderMaterial in materials:
			material.set_shader_parameter(uniform, uniforms[uniform])
		_weather.share(uniform, uniforms[uniform])
	# The weather places its grain by SCREEN_UV, over the viewport.
	var view := get_viewport_rect().size if is_inside_tree() else size
	_weather.share("view", view)
	_weather.share("hex_px", zoom_radius * to_canvas.get_scale().x)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_update_bend()
	elif what == NOTIFICATION_PREDELETE:
		for item: RID in _tile_items.values():
			RenderingServer.free_rid(item)
	elif what in RELEASE_LOST_NOTIFICATIONS:
		_gestures.reset()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_gestures.reset()


## Whether the drawn hexes still cover the board, and no more than COVER_MAX_AREA times
## what a new cover would. While the map rolls up, whether the board's middle is still
## on the drawn sheet and no more than BEND_PAN_REACH of the map's width from the anchor,
## which _view_changed() keeps within half a map of it.
func _cover_fits() -> bool:
	if size.x <= 0.0 or size.y <= 0.0:
		return true
	if (_bend.amount > 0.0) != _covered_bent:
		return false
	if _covered_bent:
		var middle := view_center()
		var reach := MapPlane.map_width() * BEND_PAN_REACH
		var same_sheet := MapPlane.sheet_of(middle.y) == MapPlane.sheet_of(_anchor.y)
		return same_sheet and absf(middle.x - _anchor.x) <= reach
	var board := Rect2(_to_plane(Vector2.ZERO) - _anchor, size / zoom_radius)
	var needed := _cover_span()
	var small_enough := _covered.get_area() <= COVER_MAX_AREA * needed.x * needed.y
	return small_enough and _covered.encloses(board)


## The size, in hex radii, of the board with COVER_MARGIN of it on each side.
func _cover_span() -> Vector2:
	return size * (1.0 + 2.0 * COVER_MARGIN) / zoom_radius


## Anchors the layers at the board's center, and picks the hexes that cover the board and
## COVER_MARGIN of its size on each side: each one that reaches into that area, even in part.
func _cover() -> void:
	_anchor = view_center()
	_tiles().set_shader_parameter("anchor", _anchor)
	_drawn = []
	_copies = {}
	_covered = Rect2()
	_cover_area = Rect2()
	_covered_bent = _bend.amount > 0.0
	if _regions.is_empty() or size.x <= 0.0 or size.y <= 0.0:
		return
	_cover_area = _bent_cover() if _covered_bent else _flat_cover()
	for hex: Dictionary in MapPlane.hexes_in(_cover_area):
		var center: Vector2 = hex["center"]
		var turn := posmod(MapPlane.sheet_of(center.y), 2)
		var drawn := {"id": hex["id"], "at": center - _anchor, "turn": turn}
		_drawn.append(drawn)
		_copies.get_or_add(hex["id"], []).append(drawn)


## The area of the plane whose hexes reach onto the board and COVER_MARGIN around it.
func _flat_cover() -> Rect2:
	var span := _cover_span()
	_covered = Rect2(-span / 2.0, span)
	var reach := Vector2(MapPlane.SQRT3 / 2.0, 1.0)
	return Rect2(_anchor + _covered.position - reach, span + reach * 2.0)


## The area of the plane the rolled-up map draws: the board's own sheet from pole to pole,
## and half the map's width and BEND_PAN_REACH more to each side of the anchor: two map
## widths. No copy past a pole.
func _bent_cover() -> Rect2:
	var height := MapPlane.sheet_height()
	var top := _sheet_top(MapPlane.sheet_of(_anchor.y))
	var half := MapPlane.map_width() * (0.5 + BEND_PAN_REACH) + MapPlane.SQRT3
	var inside := 0.001
	return Rect2(_anchor.x - half, top + inside, half * 2.0, height - inside * 2.0)


## Each hex drawn now, as visible_hexes() gives them: {"id": region id, "center": its
## center on the board}. They cover the board and a margin: see _cover().
func drawn_hexes() -> Array[Dictionary]:
	var origin := _to_board(_anchor)
	var hexes: Array[Dictionary] = []
	for hex: Dictionary in _drawn:
		var at: Vector2 = hex["at"]
		hexes.append({"id": hex["id"], "center": origin + at * zoom_radius})
	return hexes


## Moves the layers with the view, and scales those in hex radii by zoom_radius.
func _place_layers() -> void:
	var origin := _to_board(_anchor)
	var moved: Array[Node2D] = [_fills, _land, _tints, _weather, _dots, _detail, _lifted]
	for layer: Node2D in moved:
		layer.position = origin
	var scaled: Array[Node2D] = [_fills, _land, _tints, _weather, _dots, _warnings, _lifted_fill]
	for layer: Node2D in scaled:
		layer.scale = Vector2.ONE * zoom_radius


## Fades the detail in over the far dots. A layer whose alpha is 0 hides and draws nothing.
func _show_detail() -> void:
	var detail := detail_alpha()
	_tiles().set_shader_parameter("detail", detail)
	var with_detail: Array[Node2D] = [_land, _tints, _detail]
	for layer: Node2D in with_detail:
		layer.modulate.a = detail
		layer.visible = detail > 0.0
	_dots.modulate.a = 1.0 - detail
	_dots.visible = detail < 1.0
	_weather.share("detail", maxf(detail, WeatherLayer.MIN_DETAIL))
	var bent := _bend_material if _bend.amount > 0.0 else null
	var tiles := _tiles() if detail > 0.0 else bent
	if _fills.material != tiles:
		_fills.material = tiles
		_lifted_fill.material = tiles
	if _dots.material != bent:
		var plain: Array[Node2D] = [_land, _tints, _dots, _detail, _lifted]
		for layer: Node2D in plain:
			layer.material = bent


## The biome shader, which draws the textures. Far out the fills go without it.
func _tiles() -> ShaderMaterial:
	return _tile_material


func _on_resized() -> void:
	zoom_radius = clampf(zoom_radius, min_radius(), ZOOM_MAX_RADIUS)
	if _pending_focus >= 0 and size.y > 0.0:
		focus(_pending_focus)
		return
	_view_changed()


## The box around the hex, on the board.
func hex_rect(region_id: int) -> Rect2:
	var radius := _radius()
	var half := Vector2(MapPlane.SQRT3 * radius / 2.0, radius)
	return Rect2(center_of(region_id) - half, half * 2.0)


func _gui_input(event: InputEvent) -> void:
	if _gestures.handle(event):
		accept_event()


## Passes on the release of every finger the gestures hold, also when another control has
## the touch, so no finger stays down for good. The same release that reaches _gui_input()
## afterwards is then of an unknown finger and does nothing. The event stays unhandled.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or touch.pressed or not _gestures.holds_finger(touch.index):
		return
	_gestures.handle(make_input_local(touch))


## Zooms by factor around at. The zoom ends at the ball, at min_radius().
func zoom_by(factor: float, at: Vector2) -> void:
	_stop_glide()
	zoom_to(zoom_radius * factor, at)


## One step of find_species(): done, from 0 to 1, of the way from start at radius from to end
## at radius to.
func _glide_step(done: float, start: Vector2, end: Vector2, from: float, to: float) -> void:
	zoom_radius = clampf(lerpf(from, to, done), min_radius(), ZOOM_MAX_RADIUS)
	_clear_on(start.lerp(end, done))


func _stop_glide() -> void:
	if _glide != null:
		_glide.kill()
		_glide = null


func _tap(at: Vector2) -> void:
	var region_id := region_at(at)
	if region_id >= 0:
		region_tapped.emit(region_id)


## The drawn hexes of the regions that any of the sets has, each region once.
func _drawn_in(sets: Array[Dictionary]) -> Array[Dictionary]:
	var ids := {}
	for regions: Dictionary in sets:
		ids.merge(regions)
	var hexes: Array[Dictionary] = []
	for id: int in ids:
		hexes.append_array(_copies.get(id, []))
	return hexes


## The far map's dots and event marks, in hex radii.
func _draw_dots() -> void:
	var far := HexArt.new()
	for hex: Dictionary in _drawn_in([rivals, _from, _to]):
		_add_far(far, hex["id"], hex["at"], 1.0)
	for hex: Dictionary in _drawn_in([_warned_set]):
		var turn: Array = SIDE_TURNS[hex["turn"]]
		_add_warning_lines(far, hex["id"], hex["at"], 1.0, turn, FAR_WARNING_WIDTH)
	far.draw_on(_dots)


## Keeps each drawn tile that still reaches into the cover, only moved to the new _anchor,
## frees the others, and queues the tiles the cover lacks, nearest the board's middle
## first. Those that reach onto the board draw at once, and the others as the frames allow:
## drawing the whole rolled-up map in one frame stood the zoom still for 100 ms and more
## (#559), and building the land of the whole board again on each new cover made a rolling
## map jerk (#602).
func _queue_land() -> void:
	var needed := {}
	for key: Vector3i in _tile_keys_in(_cover_area):
		needed[key] = true
	for key: Vector3i in _land_tiles.keys():
		if not needed.has(key):
			_free_tile(_land_tiles[key])
			_land_tiles.erase(key)
	_land_waiting = []
	for key: Vector3i in needed:
		if _land_tiles.has(key):
			_place_tile(_land_tiles[key])
		else:
			_land_waiting.append({"key": key, "area": _tile_area(key), "hexes": [], "nodes": []})
	var middle := _anchor
	_land_waiting.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var a_area: Rect2 = a["area"]
			var b_area: Rect2 = b["area"]
			var a_far := a_area.get_center().distance_squared_to(middle)
			return a_far < b_area.get_center().distance_squared_to(middle)
	)
	_draw_waiting_land()
	var frames := (Engine.get_main_loop() as SceneTree).process_frame
	if not _land_waiting.is_empty() and not frames.is_connected(_draw_waiting_land):
		frames.connect(_draw_waiting_land)


## The part of the plane where the hex centers of the tile key lie. A key is (sheet, column
## block, row block). A block's edges lie a quarter hex right of a hex column's edge, so no
## hex center lies on one. Rows count from the sheet's top, so a tile never crosses a pole.
static func _tile_area(key: Vector3i) -> Rect2:
	var width := TILE_COLUMNS * MapPlane.SQRT3
	var top := _sheet_top(key.x) + key.z * TILE_HEIGHT
	return Rect2(key.y * width + MapPlane.SQRT3 / 4.0, top, width, TILE_HEIGHT)


## The keys of the tiles that reach into area, over every sheet it spans.
static func _tile_keys_in(area: Rect2) -> Array[Vector3i]:
	var keys: Array[Vector3i] = []
	if not area.has_area():
		return keys
	var width := TILE_COLUMNS * MapPlane.SQRT3
	var first := floori((area.position.x - MapPlane.SQRT3 / 4.0) / width)
	var last := floori((area.end.x - MapPlane.SQRT3 / 4.0) / width)
	var last_block := ceili(RegionMap.rows / float(TILE_ROWS)) - 1
	for sheet: int in range(MapPlane.sheet_of(area.position.y), MapPlane.sheet_of(area.end.y) + 1):
		var top := _sheet_top(sheet)
		var first_row := maxi(0, floori((area.position.y - top) / TILE_HEIGHT))
		var last_row := mini(last_block, floori((area.end.y - top) / TILE_HEIGHT))
		for row: int in range(first_row, last_row + 1):
			for column: int in range(first, last + 1):
				keys.append(Vector3i(sheet, column, row))
	return keys


## A move of _anchor by shift, whole map widths, as _view.x wraps or the rolled-up anchor
## jumps, moves the tiles' keys and areas with it.
## Their nodes stay where they are around _anchor, which moves by shift too.
func _shift_land(shift: float) -> void:
	var blocks := roundi(shift / (TILE_COLUMNS * MapPlane.SQRT3))
	_cover_area.position.x += shift
	var moved := {}
	for tile: Dictionary in _land_tiles.values() + _land_waiting:
		tile["key"] += Vector3i(0, blocks, 0)
		tile["area"] = _tile_area(tile["key"])
	for tile: Dictionary in _land_tiles.values():
		moved[tile["key"]] = tile
	_land_tiles = moved


## Draws waiting tiles: first each one that reaches onto the board, then the others, in
## their order, while this frame has spent less than LAND_FRAME_MSEC on them, and always one
## at least, so it ends. Far out, where the land does not show, they wait.
func _draw_waiting_land() -> void:
	if not _land_waiting.is_empty() and detail_alpha() <= 0.0:
		return
	_draw_land_on_board()
	while (
		not _land_waiting.is_empty()
		and (_tiles_this_frame() == 0 or _land_frame_usec < LAND_FRAME_MSEC * 1000.0)
	):
		_show_timed(_land_waiting.pop_front())
	var frames := (Engine.get_main_loop() as SceneTree).process_frame
	if _land_waiting.is_empty() and frames.is_connected(_draw_waiting_land):
		frames.disconnect(_draw_waiting_land)


## Draws each waiting tile that reaches onto the board, so no hex on it is ever without its
## land: a pan or a zoom out brings more of them.
func _draw_land_on_board() -> void:
	if _land_waiting.is_empty() or detail_alpha() <= 0.0:
		return
	var board := _plane_on_board()
	var later: Array[Dictionary] = []
	for tile: Dictionary in _land_waiting:
		var area: Rect2 = tile["area"]
		if area.intersects(board):
			_show_timed(tile)
		else:
			later.append(tile)
	_land_waiting = later


## How many tiles this frame has drawn so far.
func _tiles_this_frame() -> int:
	return _land_frame_tiles if _land_frame == Engine.get_process_frames() else 0


## Shows the tile, and counts it and the time it took for this frame.
func _show_timed(tile: Dictionary) -> void:
	if _land_frame != Engine.get_process_frames():
		_land_frame = Engine.get_process_frames()
		_land_frame_tiles = 0
		_land_frame_usec = 0
	var start := Time.get_ticks_usec()
	_show_tile(tile)
	_land_frame_usec += Time.get_ticks_usec() - start
	_land_frame_tiles += 1


## Builds the tile's borders and props, in hex radii, and puts them on the board. The art
## goes on a canvas item of the node's own, which Godot does not clear when the node draws
## again, as it does each time the land shows after it was hidden far out: building all
## the tiles again then stood the zoom still.
func _show_tile(tile: Dictionary) -> void:
	var area: Rect2 = tile["area"]
	var key: Vector3i = tile["key"]
	var turn := posmod(key.x, 2)
	var hexes: Array[Dictionary] = []
	for hex: Dictionary in MapPlane.hexes_in(area):
		var center: Vector2 = hex["center"]
		hexes.append({"id": hex["id"], "at": center - area.position, "turn": turn})
	tile["hexes"] = hexes
	var parts: Array[Node2D] = [_land_borders, _land_props]
	var art_of: Array[Callable] = [_hex_borders, _hex_props]
	for index: int in parts.size():
		var node := Node2D.new()
		node.use_parent_material = true
		parts[index].add_child(node)
		var item := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, node.get_canvas_item())
		RenderingServer.canvas_item_set_use_parent_material(item, true)
		_tile_art_of(hexes, art_of[index]).draw_on_item(item)
		_tile_items[node] = item
		tile["nodes"].append(node)
	_place_tile(tile)
	_land_tiles[key] = tile


func _tile_art_of(hexes: Array[Dictionary], art_of: Callable) -> HexArt:
	_tile_builds += 1
	var art := HexArt.new()
	for hex: Dictionary in hexes:
		art.add(art_of.call(hex), hex["at"])
	return art


## Puts the tile's nodes at its place around _anchor.
func _place_tile(tile: Dictionary) -> void:
	var area: Rect2 = tile["area"]
	for node: Node2D in tile["nodes"]:
		node.position = area.position - _anchor


## Frees the tile's nodes and their canvas items.
func _free_tile(tile: Dictionary) -> void:
	for node: Node2D in tile["nodes"]:
		RenderingServer.free_rid(_tile_items[node])
		_tile_items.erase(node)
		node.free()


## Frees every tile and drops those that wait: a new map may have other biomes.
func _drop_land() -> void:
	for tile: Dictionary in _land_tiles.values():
		_free_tile(tile)
	_land_tiles = {}
	_land_waiting = []


func _hex_borders(hex: Dictionary) -> HexArt:
	return _border_art(hex["id"], hex["turn"])


func _hex_props(hex: Dictionary) -> HexArt:
	return _props_art(hex["id"])


## Each hex whose land is drawn now, as visible_hexes() gives them.
func land_hexes() -> Array[Dictionary]:
	var origin := _to_board(_anchor)
	var hexes: Array[Dictionary] = []
	for tile: Dictionary in _land_tiles.values():
		# The place comes from the drawn node, so a tile drawn at the wrong place shows.
		var offset: Vector2 = (tile["nodes"][0] as Node2D).position
		for hex: Dictionary in tile["hexes"]:
			var at: Vector2 = hex["at"]
			hexes.append({"id": hex["id"], "center": origin + (at + offset) * zoom_radius})
	return hexes


## The tiles of the cover that still wait to be drawn.
func land_waiting() -> int:
	return _land_waiting.size()


## The tints of closed hexes, in hex radii.
func _draw_tints_layer() -> void:
	var tints := HexArt.new()
	var tint := HexArt.new()
	tint.draw_colored_polygon(MapPlane.corners(Vector2.ZERO, 1.0).slice(0, 6), CLOSED_COLOR)
	for hex: Dictionary in _drawn_in([_closed_set]):
		tints.add(tint, hex["at"])
	var light := HexArt.new()
	light.draw_colored_polygon(MapPlane.corners(Vector2.ZERO, 1.0).slice(0, 6), HARSH_COLOR)
	for hex: Dictionary in _drawn_in([_harsh_set]):
		tints.add(light, hex["at"])
	tints.draw_on(_tints)


## The line around the area of the coming events, in hex radii, in one call to the renderer.
func _draw_warnings_layer() -> void:
	var lines := HexArt.new()
	for hex: Dictionary in _drawn_in([_warned_set]):
		var turn: Array = SIDE_TURNS[hex["turn"]]
		_add_warning_lines(lines, hex["id"], hex["at"], 1.0, turn, WARNING_WIDTH)
	lines.draw_on(_warnings)


## The map's sides of the warned hex that face no warned hex, where the line around the
## area of the coming events runs. None for a hex that is not warned.
func warning_sides(region_id: int) -> Array[int]:
	var sides: Array[int] = []
	if not _warned_set.has(region_id):
		return sides
	for side: int in MapPlane.SIDE_NEIGHBOURS.size():
		if not _warned_set.has(MapPlane.neighbour_across(region_id, side)):
			sides.append(side)
	return sides


## The hex's warning_sides() around center, turned as turn says, one of SIDE_TURNS. width is
## in hex radii; a round end on each line closes the gap at a corner.
func _add_warning_lines(
	art: HexArt, id: int, center: Vector2, radius: float, turn: Array, width: float
) -> void:
	var outline := MapPlane.corners(center, radius)
	var thick := radius * width
	for side: int in warning_sides(id):
		var drawn: int = turn[side]
		art.draw_polyline(outline.slice(drawn, drawn + 2), WARNING_COLOR, thick)
		art.draw_circle(outline[drawn], thick / 2.0, WARNING_COLOR)
		art.draw_circle(outline[drawn + 1], thick / 2.0, WARNING_COLOR)


func _draw_detail() -> void:
	if detail_alpha() <= 0.0:
		return
	for hex: Dictionary in _drawn_in([{heading: true}]):
		_draw_heading(_detail, hex["id"], _px_center(hex))


## The center of the drawn hex in the layers drawn in px around _anchor.
func _px_center(hex: Dictionary) -> Vector2:
	var at: Vector2 = hex["at"]
	return at * _radius()


func _draw_marks_layer() -> void:
	if detail_alpha() <= 0.0:
		return
	var listed: Array[int] = fought + _flashed + shrinking
	_draw_marks(_marks, _in_px(_drawn_in([_from, _to, rivals, _as_set(listed)])))


## The drawn hexes as {"id": region id, "center": _px_center()}.
func _in_px(hexes: Array[Dictionary]) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	for hex: Dictionary in hexes:
		placed.append({"id": hex["id"], "center": _px_center(hex)})
	return placed


func _draw_sparks() -> void:
	if detail_alpha() <= 0.0 or sparks.is_empty():
		return
	var glow := _spark_glow()
	for hex: Dictionary in _drawn_in([_as_set(sparks)]):
		draw_spark(_sparks, _spark_box(_px_center(hex)), glow)


## From 0 to 1, how bright the sparks pulse now.
func _spark_glow() -> float:
	return (1.0 - cos(TAU * _pulse_time / SPARK_PULSE_SECONDS)) / 2.0


## The art of the hex: its props, and its borders for each SIDE_TURNS index once a copy
## turned that way shows. Built again when the hex's biome or a neighbour's changed since,
## as an event may change them, never by a zoom or a pan.
func _art_of(id: int) -> Dictionary:
	var art: Dictionary = _art.get(id, {})
	if art.is_empty() or _biomes_around(art["around"]) != art["biomes"]:
		var around := PackedInt32Array([id])
		for side: int in MapPlane.SIDE_NEIGHBOURS.size():
			around.append(MapPlane.neighbour_across(id, side))
		art = {"around": around, "biomes": _biomes_around(around), "borders": {}}
		art["props"] = _build_props_art(id)
		_art[id] = art
		art_builds[id] = art_builds.get(id, 0) + 1
	return art


## The biomes of the regions, "" for one off the map.
func _biomes_around(regions: PackedInt32Array) -> PackedStringArray:
	var biomes := PackedStringArray()
	for region: int in regions:
		biomes.append(_biomes.get(region, ""))
	return biomes


func _props_art(id: int) -> HexArt:
	return _art_of(id)["props"]


## The hex's borders around its center at radius 1, drawn as SIDE_TURNS[turn] turns them.
func _border_art(id: int, turn: int) -> HexArt:
	var borders: Dictionary = _art_of(id)["borders"]
	if not borders.has(turn):
		var art := HexArt.new()
		var outline := MapPlane.corners(Vector2.ZERO, 1.0)
		for side: int in border_sides(id):
			_draw_border(art, id, side, SIDE_TURNS[turn], outline)
		borders[turn] = art
	return borders[turn]


## The hex's props around its center at radius 1. None without a planet.
func _build_props_art(id: int) -> HexArt:
	var art := HexArt.new()
	if _planet == null:
		return art
	var biome: String = _biomes.get(id, "")
	for prop: Dictionary in hex_props(id):
		HexProps.draw(art, Vector2.ZERO, 1.0, prop, biome, _palettes)
	return art


## The smooth border to the hex across the side. At the map's rim it draws nothing.
func _draw_border(
	art: HexArt, id: int, side: int, turn: Array, outline: PackedVector2Array
) -> void:
	var across := MapPlane.neighbour_across(id, side)
	if across < 0:
		return
	var biomes := PackedStringArray([_biomes.get(id, ""), _biomes.get(across, "")])
	var fills := PackedColorArray()
	for biome: String in biomes:
		fills.append(_biome_colors.get(biome, UNKNOWN_BIOME_COLOR))
	var drawn: int = turn[side]
	var ends := outline.slice(drawn, drawn + 2)
	var center := (outline[0] + outline[3]) / 2.0
	var line := border_line(id, side, turn, outline)
	BorderStrip.draw(art, line, ends, center, biomes, fills)


## The drawn line of the hex's side on the outline, the side turned as turn says, one of
## SIDE_TURNS. Where it is one of two borders at a corner, it leaves the corner in the mean
## of the two borders' directions, so the two curves join without a bend.
func border_line(
	id: int, side: int, turn: Array, outline: PackedVector2Array
) -> PackedVector2Array:
	var drawn: int = turn[side]
	var center := (outline[0] + outline[3]) / 2.0
	var start := outline[drawn]
	var end := outline[drawn + 1]
	var before := posmod(drawn - 1, 6)
	var after := posmod(drawn + 1, 6)
	var leaves := PackedVector2Array(
		[
			_leave(id, side, center, [start, end, outline[before]], turn[before]),
			_leave(id, side, center, [end, start, outline[posmod(drawn + 2, 6)]], turn[after]),
		]
	)
	return BorderStrip.smooth(_world_seed, id, side, PackedVector2Array([start, end]), leaves)


## The direction the border on the hex's side leaves a corner, or Vector2.ZERO where the
## corner is not one of exactly two borders. points holds the corner, the side's other
## end and the far end of the hex's other side, the map's side other, which meets the side
## there. The corner's third line runs straight out from center, between the hexes across
## the two.
func _leave(id: int, side: int, center: Vector2, points: Array[Vector2], other: int) -> Vector2:
	var near := MapPlane.neighbour_across(id, side)
	var far := MapPlane.neighbour_across(id, other)
	var other_border: bool = far >= 0 and _biomes.get(far) != _biomes.get(id)
	var outward_border: bool = far >= 0 and near >= 0 and _biomes.get(far) != _biomes.get(near)
	if other_border == outward_border:
		return Vector2.ZERO
	var at := points[0]
	var away := points[2] - at if other_border else at - center
	return ((points[1] - at).normalized() - away.normalized()).normalized()


## A hex far out: a white dot where the species lives and a dot in the rival's color where a
## rival lives, side by side when both do. The warning line goes around the whole area: see
## _add_warning_lines().
func _add_far(art: HexArt, id: int, center: Vector2, radius: float) -> void:
	var species := _drawn_population(id) >= 0.5
	var shared := species and rivals.has(id)
	var shift := Vector2(radius * SHARED_SHIFT, 0) if shared else Vector2.ZERO
	var dot := radius * DOT_SIZE * (SHARED_SCALE * 1.4 if shared else 1.0)
	if rivals.has(id):
		var color: Color = rivals[id]["color"]
		art.draw_circle(center + shift, dot, color)
	if species:
		art.draw_circle(center - shift, dot, SPECIES_DOT_COLOR)


func _draw_heading(canvas: CanvasItem, id: int, center: Vector2) -> void:
	if id == heading:
		canvas.draw_polyline(
			MapPlane.corners(center, _radius() - OUTLINE_WIDTH), HEADING_COLOR, OUTLINE_WIDTH
		)


## The fading outline of a hex of the newest fights.
func _draw_fight_glow(canvas: CanvasItem, id: int, center: Vector2) -> void:
	if fight_glow > 0.0 and _flashed.has(id):
		var glow := Color(FIGHT_COLOR, fight_glow)
		var outline := MapPlane.corners(center, _radius() - OUTLINE_WIDTH)
		canvas.draw_polyline(outline, glow, OUTLINE_WIDTH)


## The props a hex shows for its biome now. _art_of() keeps them drawn.
func hex_props(id: int) -> Array[Dictionary]:
	return HexProps.props(_world_seed, id, _biomes.get(id, ""), _planet)


func _draw_tints(canvas: CanvasItem, id: int, outline: PackedVector2Array) -> void:
	if _closed_set.has(id):
		canvas.draw_colored_polygon(outline.slice(0, 6), CLOSED_COLOR)
	elif _harsh_set.has(id):
		canvas.draw_colored_polygon(outline.slice(0, 6), HARSH_COLOR)


## The marks of the hexes, each {"id": region id, "center": its center on canvas}. Every
## circle goes into one art, then all outlines and all numbers follow, so the renderer gets a few
## calls and not a few for each hex.
func _draw_marks(canvas: CanvasItem, hexes: Array[Dictionary]) -> void:
	var font := get_theme_default_font()
	for hex: Dictionary in hexes:
		_draw_fight_glow(canvas, hex["id"], hex["center"])
	circles_of(hexes, {}).draw_on(canvas)
	var numbers := _numbers_on(hexes)
	for number: Dictionary in numbers:
		draw_number_outline(canvas, font, number["center"], number["text"], NUMBER_SIZE)
	for number: Dictionary in numbers:
		draw_number(canvas, font, number["center"], number["text"], NUMBER_SIZE)
	# Over the circles, so a full population cannot hide where a fight happened.
	for hex: Dictionary in hexes:
		if fought.has(hex["id"]):
			var box := _badge_box(hex["center"], FIGHT_ICON_DROP)
			canvas.draw_texture_rect(FIGHT_ICON, box, false, FIGHT_COLOR)
	for hex: Dictionary in hexes:
		if shrinking.has(hex["id"]):
			draw_shrink(canvas, _shrink_box(hex["center"]))


func _draw_lift_shadow() -> void:
	_lifted.draw_set_transform_matrix(_from_board())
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
	var center := _flat_center(id) + LIFT_SHADOW_OFFSET
	for layer: int in range(LIFT_SHADOW_LAYERS - 1, -1, -1):
		var grow := lifted_scale() * (1.0 + LIFT_SHADOW_SPREAD * layer)
		shapes.append(MapPlane.corners(center, _radius() * grow).slice(0, 6))
	return shapes


## The color of one shadow layer: an equal share of LIFT_SHADOW_COLOR's alpha, faded in
## as the hex lifts.
func lift_shadow_color() -> Color:
	var alpha := LIFT_SHADOW_COLOR.a / LIFT_SHADOW_LAYERS * clampf(lift, 0.0, 1.0)
	return Color(LIFT_SHADOW_COLOR, alpha)


## The lifted hex's biome, as _draw_fills draws it in hex radii, grown by lifted_scale().
## The shader lays out the pattern before the transform, so the texture grows with the hex
## and stands apart from neighbours of the same biome. It covers the hex, its outlines and
## its marks on the board, so _draw_lifted_marks draws them again.
func _draw_lifted_fill() -> void:
	var id := lifted_region()
	if id < 0:
		return
	var at := _nearest_copy(id) - _anchor
	var grow := lifted_scale()
	_lifted_fill.draw_set_transform(at * (1.0 - grow), 0.0, Vector2.ONE * grow)
	_draw_fill(_lifted_fill, MapPlane.corners(at, 1.0).slice(0, 6), _biomes.get(id, ""))


## From the board to the layers drawn in px around _anchor.
func _from_board() -> Transform2D:
	return Transform2D(0.0, -_to_board(_anchor))


## The lifted hex's tints, edge, outlines and marks, grown with it. The edge goes all
## around, so the hex stands out on a neighbour of its own biome.
func _draw_lifted_marks() -> void:
	var id := lifted_region()
	if id < 0:
		return
	var radius := _radius()
	var center := _flat_center(id)
	var outline := MapPlane.corners(center, radius)
	var lifted := _from_board() * lift_transform()
	_lifted_marks.draw_set_transform_matrix(lifted)
	var turn := side_turn(center)
	if not detailed():
		var far := HexArt.new()
		_add_far(far, id, center, radius)
		_add_warning_lines(far, id, center, radius, turn, FAR_WARNING_WIDTH)
		far.draw_on(_lifted_marks)
		_lifted_marks.draw_polyline(outline, EDGE_COLOR, EDGE_WIDTH)
		return
	var at_radius := Transform2D(0.0, Vector2.ONE * radius, 0.0, center)
	_lifted_marks.draw_set_transform_matrix(lifted * at_radius)
	_props_art(id).draw_on(_lifted_marks)
	_lifted_marks.draw_set_transform_matrix(lifted)
	_draw_tints(_lifted_marks, id, outline)
	_lifted_marks.draw_polyline(outline, EDGE_COLOR, EDGE_WIDTH)
	var lines := HexArt.new()
	_add_warning_lines(lines, id, center, radius, turn, WARNING_WIDTH)
	lines.draw_on(_lifted_marks)
	_draw_heading(_lifted_marks, id, center)
	_draw_marks(_lifted_marks, [{"id": id, "center": center}])


## The lifted hex's spark, grown with it. Far out it shows none, as the board's marks.
func _draw_lifted_spark() -> void:
	var id := lifted_region()
	if id < 0 or not detailed() or not sparks.has(id):
		return
	_lifted_sparks.draw_set_transform_matrix(_from_board() * lift_transform())
	draw_spark(_lifted_sparks, _spark_box(_flat_center(id)), _spark_glow())


## Covers the board anew (see _cover()) and redraws every layer of the board and the
## lifted hex, which shows the board's marks too.
func _redraw() -> void:
	_cover()
	_weather.cover(_drawn, _anchor)
	_fills.queue_redraw()
	_queue_land()
	_tints.queue_redraw()
	_warnings.queue_redraw()
	_dots.queue_redraw()
	_redraw_at_zoom()


## The layers whose sizes are in px: the heading outline, marks, sparks and the lifted hex.
func _redraw_at_zoom() -> void:
	_marks_zoom = zoom_radius
	_redraw_detail()
	_redraw_marks()
	_redraw_sparks()
	_redraw_lifted()


## The layers that show the heading outline: the detail and the lifted hex's marks.
func _redraw_detail() -> void:
	_detail.queue_redraw()
	_lifted_marks.queue_redraw()


func _redraw_marks() -> void:
	_marks.queue_redraw()
	_lifted_marks.queue_redraw()


func _redraw_sparks() -> void:
	_sparks.queue_redraw()
	_lifted_sparks.queue_redraw()


func _redraw_lifted() -> void:
	_lifted.queue_redraw()
	_lifted_fill.queue_redraw()
	_lifted_marks.queue_redraw()
	_lifted_sparks.queue_redraw()


## Every fill in one call to the renderer, as HexArt draws the land.
func _draw_fills() -> void:
	if _drawn.is_empty():
		return
	var outline := MapPlane.corners(Vector2.ZERO, 1.0)
	var fan := PackedVector2Array()
	for corner: int in range(1, 5):
		fan.append_array([outline[0], outline[corner], outline[corner + 1]])
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var paints := {}
	for hex: Dictionary in _drawn:
		var biome: String = _biomes.get(hex["id"], "")
		if not paints.has(biome):
			paints[biome] = _paint_of(biome, fan.size())
		points.append_array(Transform2D(0.0, hex["at"]) * fan)
		colors.append_array(paints[biome]["colors"])
		uvs.append_array(paints[biome]["uvs"])
	RenderingServer.canvas_item_add_triangle_array(
		_fills.get_canvas_item(), PackedInt32Array(), points, colors, uvs
	)


## What a fill of the biome carries at each of count points: its colour, and the biome's
## index in BIOME_COLORS as UV.x, which picks its pattern in the shader.
func _paint_of(biome: String, count: int) -> Dictionary:
	var index := BIOME_COLORS.keys().find(biome)
	if index < 0:
		index = UNKNOWN_BIOME_INDEX
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(fill_color(biome))
	var uvs := PackedVector2Array()
	uvs.resize(count)
	uvs.fill(Vector2(index, 0))
	return {"colors": colors, "uvs": uvs}


func _draw_fill(canvas: CanvasItem, shape: PackedVector2Array, biome: String) -> void:
	var paint := _paint_of(biome, shape.size())
	canvas.draw_polygon(shape, paint["colors"], paint["uvs"])


## The flat colour a hex of the biome has on this planet, as the far zoom shows it.
func fill_color(biome: String) -> Color:
	return _biome_colors.get(biome, UNKNOWN_BIOME_COLOR)


## The circles of the hexes, each {"id", "center"}, in one art. Each different circle is
## built once into built and copied to every hex that shows it: working out a ring point by
## point costs far more than a copy. built must live for one draw only, since the radii
## change with the zoom.
func circles_of(hexes: Array[Dictionary], built: Dictionary) -> HexArt:
	var circles := HexArt.new()
	for hex: Dictionary in hexes:
		_add_circles(circles, built, hex["id"], hex["center"])
	return circles


## The species' circle on the hex, that of the rival that holds it, or both side by side in
## a shared region.
func _add_circles(circles: HexArt, built: Dictionary, region_id: int, center: Vector2) -> void:
	var population := _drawn_population(region_id)
	var shrink := SHARED_SCALE if is_shared(region_id) else 1.0
	if population >= 0.5:
		var radius := _circle_radius(_radius(), population) * shrink
		var fill := _mark_color(POPULATION_COLOR)
		var ring := _mark_color(POPULATION_RING)
		circles.add(_built_circle(built, radius, fill, ring), center + _species_shift(region_id))
	if rivals.has(region_id):
		var rival: Dictionary = rivals[region_id]
		var radius := _circle_radius(_radius(), rival["size"]) * shrink
		var ring := _mark_color(RIVAL_EDGE_COLOR)
		var circle := _built_circle(built, radius, rival["color"], ring)
		circles.add(circle, center - _species_shift(region_id))


## The circle around Vector2.ZERO, from built, or built now and kept there. The radius is
## rounded to CIRCLE_STEP, so circles of nearly the same size share one.
func _built_circle(built: Dictionary, radius: float, fill: Color, ring: Color) -> HexArt:
	var rounded := snappedf(radius, CIRCLE_STEP)
	var key := [rounded, fill, ring]
	if not built.has(key):
		var circle := HexArt.new()
		circle.draw_ringed(Vector2.ZERO, rounded, fill, ring, EDGE_WIDTH)
		built[key] = circle
	return built[key]


## The numbers in the circles of _add_circles(), each {"text", "center"}.
func _numbers_on(hexes: Array[Dictionary]) -> Array[Dictionary]:
	var numbers: Array[Dictionary] = []
	for hex: Dictionary in hexes:
		var region_id: int = hex["id"]
		var center: Vector2 = hex["center"]
		var shift := _species_shift(region_id)
		if rivals.has(region_id):
			var size_of: int = rivals[region_id]["size"]
			numbers.append({"text": short_number(size_of), "center": center - shift})
		var population := _drawn_population(region_id)
		if population >= 0.5:
			numbers.append({"text": short_number(roundi(population)), "center": center + shift})
	return numbers


## Whether the species and a rival both live in the region, as drawn now.
func is_shared(region_id: int) -> bool:
	return rivals.has(region_id) and _drawn_population(region_id) >= 0.5


## The center of the species' circle: the hex center, or its left side in a shared region.
func population_center(region_id: int) -> Vector2:
	return _bend.bent(_flat_center(region_id) + _species_shift(region_id))


## The center of the rival's circle: the hex center, or its right side in a shared region.
func rival_center(region_id: int) -> Vector2:
	return _bend.bent(_flat_center(region_id) - _species_shift(region_id))


## From the hex center to the species' circle. The rival's lies as far to the other side.
func _species_shift(region_id: int) -> Vector2:
	return Vector2(-SHARED_SHIFT * _radius(), 0) if is_shared(region_id) else Vector2.ZERO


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


## The text centered on the spot, in NUMBER_COLOR.
static func draw_number(
	canvas: CanvasItem, font: Font, center: Vector2, text: String, font_size: int
) -> void:
	var baseline := _baseline(font, center, text, font_size)
	canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, NUMBER_COLOR)


## The outline of draw_number() with the same arguments. Draw it first.
static func draw_number_outline(
	canvas: CanvasItem, font: Font, center: Vector2, text: String, font_size: int
) -> void:
	canvas.draw_string_outline(
		font,
		_baseline(font, center, text, font_size),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		roundi(font_size * NUMBER_OUTLINE),
		NUMBER_OUTLINE_COLOR
	)


## Where the text starts so that it stands centered on the spot.
static func _baseline(font: Font, center: Vector2, text: String, font_size: int) -> Vector2:
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return center + Vector2(-text_size.x / 2.0, text_size.y / 4.0)


## A mark colour in the planet's own palette: the badge and ring constants are written
## in PlanetPalette.DEFAULT, so MARKS can hold them; every other colour stays as it is.
static func tinted(color: Color) -> Color:
	var palette := PlanetPalette.current()
	match color:
		POPULATION_COLOR:
			return Color(palette["background"] as Color, POPULATION_COLOR.a)
		POPULATION_RING:
			return palette["foam"]
		RIVAL_EDGE_COLOR:
			return palette["background"]
	return color


## tinted(color), looked up once per colour and kept.
func _mark_color(color: Color) -> Color:
	if not _tinted.has(color):
		_tinted[color] = tinted(color)
	return _tinted[color]


## A round mark in fill with a ring of EDGE_WIDTH, as the board and the Map guide draw
## the population circles.
static func draw_ringed(
	canvas: CanvasItem, center: Vector2, radius: float, fill: Color, ring: Color
) -> void:
	canvas.draw_circle(center, radius, fill)
	canvas.draw_arc(center, radius, 0.0, TAU, 24, ring, EDGE_WIDTH)


## Region id → the population the board draws now, mid-animation as well.
func drawn_populations() -> Dictionary:
	var drawn := {}
	for id: int in _to.keys() + _from.keys():
		drawn[id] = lerpf(_from.get(id, 0), _to.get(id, 0), blend)
	return drawn


## The hex radius, center to corner, at the current zoom.
func _radius() -> float:
	return zoom_radius
