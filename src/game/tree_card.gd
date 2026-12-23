## One trait on the skill tree's map, a card of SIZE: left a round medallion in the band's
## colour, darker at the rim, with the icon of the trait's largest positive stat and a pip
## per tier on its rim, or a gold ring on the Spark of Mind; right of it the name, the stat
## changes and the tie line, which names the trait's opposite or a fusion's parents. Across
## the card's top edge on the right: the cost in a gem, or a check mark on a held trait, and
## left of it the marks for ground, rarity and drift. The card is a button: the tree screen
## gives it all it shows in one call to show_card, which restyles only what changed.
##
##   var card: Button = TreeCard.new()
##   card.setup(entry)
##   card.show_card({
##   	"ties": TraitTies.card_lines(game, id), "look": look, "fill": fill,
##   	"medallion": medallion_color, "glow": Color.TRANSPARENT, "shut": false,
##   	"border": TreeCard.NO_BORDER, "top": TreeCard.Top.COST, "cost": game.cost(id),
##   	"cost_color": Color.BLACK, "ground": opens_ground, "drift": fading,
##   })
extends Button

enum Top { NONE, COST, HELD }

const TraitCard := preload("res://src/game/trait_card.gd")
const TraitTies := preload("res://src/game/trait_ties.gd")
const TraitMarks := preload("res://src/game/trait_marks.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

## Half the width of a phone, so a page shows its tier and a strip of the next ones.
const SIZE := Vector2(360, 128)
const CORNER := 18
## The theme type variation of a card.
const THEME_TYPE := &"SmallButton"
const MEDALLION_SIZE := 72.0
const MEDALLION_LEFT := 8.0
const MEDALLION_RIM := 6.0
const MEDALLION_ICON_SIZE := 44.0
## The medallion of a trait the species cannot evolve yet, or has closed.
const MUTED_MEDALLION := Color("5a5f68")
## The icon on the medallion, dark on its light colours.
const ICON_COLOR := Color("1c2129")
const PIP_RADIUS := 4.5
const PIP_COLOR := Color("fff4d6")
## Degrees between two pips, which spread from the bottom of the rim.
const PIP_STEP := 24.0
const SPARK_COLOR := Color("f2c14e")
const SPARK_RING_WIDTH := 5.0
## The name, the stats and the tie line start right of the medallion.
const TEXT_LEFT := 2 * MEDALLION_LEFT + MEDALLION_SIZE
const TEXT_RIGHT := 8.0
const TEXT_WIDTH := SIZE.x - TEXT_LEFT - TEXT_RIGHT
## The name, on one line: a little tighter than the theme's font, so the longest name the
## trait words can make fits.
const NAME_FONT_SIZE := 24
const NAME_GLYPH_SPACING := -1
const NAME_HEIGHT := 34.0
## Above the name at least: the part of the gem and the marks inside the card.
const TOP_ROOM := 12.0
## The stat changes, one line. Smaller than the name, so three changes fit.
const STATS_FONT_SIZE := 18
const STATS_ICON_SIZE := 22
const STATS_SPACE_SPACING := -3
const STATS_HEIGHT := 26.0
const TIE_FONT_SIZE := 18
const TIE_HEIGHT := 26.0
## The opposite named on a card, and the border of the cards a bubble names.
const EXCLUSIVE_COLOR := Color("ff9f43")
## A parent of a fusion that the species holds.
const HELD_PARENT_COLOR := Color("9be38a")
## The gem sits across the card's top edge: GEM_RISE above it, the rest inside.
const GEM_SIZE := Vector2(38, 34)
const GEM_RISE := 23.0
const GEM_RIGHT := 10.0
const GEM_FONT_SIZE := 17
const CHECK_COLOR := Color("9be38a")
const CHECK_WIDTH := 4.0
## A mark on the top edge, on a disc of the background so it reads over the edge.
const MARK_SIZE := 26.0
const MARK_GAP := 4.0
const STRIKE_WIDTH := 3.0
const SHADOW_COLOR := Color(0, 0, 0, 0.45)
const SHADOW_SIZE := 6
const SHADOW_OFFSET := Vector2(0, 4)
const GLOW_SIZE := 10
const GLOW_ALPHA := 0.35
## The thin lighter line along the top edge.
const SHINE_WIDTH := 2
const SHINE_LIGHTEN := 0.25
## The marks, in their order from the gem leftwards.
const MARK_NAMES: Array[String] = ["Ground", "Rare", "Drift"]
## The "border" of show_card when the card shows only its look's outline.
const NO_BORDER := {"width": 0, "color": Color.TRANSPARENT}
## The keys of show_card's value that each part of the card shows.
const TIE_KEYS: Array[String] = ["ties"]
const LOOK_KEYS: Array[String] = ["look", "fill", "medallion", "glow", "shut"]
const BORDER_KEYS: Array[String] = ["border"]
const TOP_KEYS: Array[String] = ["top", "cost", "cost_color"]
const MARK_KEYS: Array[String] = ["ground", "drift"]

## How often show_card changed the card: a refresh that changes nothing adds none.
var restyles := 0

var _kind_color := TraitCard.DEFAULT_KIND_COLOR
var _medallion_color := MUTED_MEDALLION
var _icon: Texture2D
var _pips := 0
var _spark := false
var _top := Top.NONE
var _cost := 0
var _cost_color := TraitCard.COST_TEXT_COLOR
var _strike_color := Color.GRAY
var _tie_lines := 0
## The kind of each shown tie line, from TraitTies, and the card's text colour.
var _tie_kinds: Array[String] = []
var _tie_text_color := Color.WHITE
## What show_card showed last.
var _shown := {}
## The look's outline, kept so that show_border can bring it back.
var _outline := {"outline": Color.TRANSPARENT, "outline_width": 0, "fill": Color.TRANSPARENT}
var _border := NO_BORDER


## Builds the card for the tree entry. Call once, before it shows.
func setup(entry: Dictionary) -> void:
	name = entry["id"]
	text = entry["name"]
	size = SIZE
	custom_minimum_size = SIZE
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	theme_type_variation = THEME_TYPE
	add_theme_font_override("font", _name_font())
	add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	var kind: String = entry.get("kind", "")
	_kind_color = TraitCard.KIND_COLORS.get(kind, TraitCard.DEFAULT_KIND_COLOR)
	var tier := int(entry["tier"])
	_spark = tier == TraitCatalog.SPARK_TIER
	_pips = tier if tier > TraitCatalog.ROOT_TIER and not _spark else 0
	if tier != TraitCatalog.ROOT_TIER:
		_icon = _medallion_icon(entry)
	_add_layer("Medallion", _draw_medallion)
	_add_layer("Strike", _draw_strike)
	add_child(_new_stats(entry))
	for tie_name: String in ["Tie", "Tie2"]:
		add_child(_new_tie(tie_name))
	var gem := _add_layer("Gem", _draw_top)
	gem.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gem.position = Vector2(SIZE.x - GEM_RIGHT - GEM_SIZE.x, -GEM_RISE)
	gem.size = GEM_SIZE
	var drawers: Array[Callable] = [
		TraitMarks.draw_ground, TraitMarks.draw_rare, TraitMarks.draw_drift
	]
	for index: int in MARK_NAMES.size():
		var mark := _add_layer(MARK_NAMES[index], _draw_mark.bind(drawers[index]))
		mark.set_anchors_preset(Control.PRESET_TOP_LEFT)
		mark.size = Vector2(MARK_SIZE, MARK_SIZE)
		mark.visible = false
	(get_node("Rare") as Control).visible = entry.get(SkillTree.RARE, false)
	_lay_out()


## Everything the card shows: "ties" as for show_ties, "look", "fill", "medallion", "glow"
## and "shut" as for show_look, "border" as {"width", "color"} for show_border, "top",
## "cost" and "cost_color" as for show_top, and "ground" and "drift" as for show_marks.
## Does nothing when it equals the value shown last, and else applies only the parts that
## differ.
func show_card(shown: Dictionary) -> void:
	if shown == _shown:
		return
	restyles += 1
	if _differs(shown, TIE_KEYS):
		show_ties(shown["ties"])
	if _differs(shown, LOOK_KEYS):
		show_look(shown["look"], shown["fill"], shown["medallion"], shown["glow"], shown["shut"])
	if _differs(shown, BORDER_KEYS):
		show_border(shown["border"]["width"], shown["border"]["color"])
	if _differs(shown, TOP_KEYS):
		show_top(shown["top"], shown["cost"], shown["cost_color"])
	if _differs(shown, MARK_KEYS):
		show_marks(shown["ground"], shown["drift"])
	_shown = shown


## The card's state: look holds "fill", "text", "outline" and "outline_width"; glow, when
## not transparent, shines around the card; struck draws a line through the name.
func show_look(look: Dictionary, fill: Color, medallion: Color, glow: Color, struck: bool) -> void:
	_medallion_color = medallion
	_strike_color = look["text"]
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(CORNER)
	style.content_margin_left = TEXT_LEFT
	style.content_margin_right = TEXT_RIGHT
	var name_top := _name_top()
	style.content_margin_top = name_top
	style.content_margin_bottom = SIZE.y - name_top - NAME_HEIGHT
	_outline = {"outline": look["outline"], "outline_width": look["outline_width"], "fill": fill}
	_apply_border(style)
	style.shadow_color = SHADOW_COLOR
	style.shadow_size = SHADOW_SIZE
	style.shadow_offset = SHADOW_OFFSET
	if glow.a > 0.0:
		style.shadow_color = Color(glow, GLOW_ALPHA)
		style.shadow_size = GLOW_SIZE
		style.shadow_offset = Vector2.ZERO
	for style_name: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(style_name, style)
	for color_name: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		add_theme_color_override(color_name, look["text"])
	# The stat icons carry their own tint, which default_color does not reach.
	(get_node("Stats") as RichTextLabel).self_modulate = look["text"]
	(get_node("Strike") as Control).visible = struck
	_tie_text_color = look["text"]
	_color_ties()
	for layer: String in ["Medallion", "Strike"]:
		(get_node(layer) as Control).queue_redraw()


## A border of width in the colour over the card's look, such as for the tapped card. A
## width of 0 brings back the look's own outline. A later show_look keeps the border.
func show_border(width: int, color: Color) -> void:
	_border = {"width": width, "color": color}
	if has_theme_stylebox_override("normal"):
		_apply_border(get_theme_stylebox("normal") as StyleBoxFlat)


## The tie line, as from TraitTies.card_lines: at most two lines.
func show_ties(lines: Array[Dictionary]) -> void:
	_tie_kinds.clear()
	var labels: Array[Label] = [get_node("Tie") as Label, get_node("Tie2") as Label]
	for index: int in labels.size():
		var shown := index < lines.size()
		labels[index].visible = shown
		labels[index].text = lines[index]["text"] if shown else ""
		if shown:
			_tie_kinds.append(lines[index]["kind"])
	_tie_lines = mini(lines.size(), labels.size())
	_color_ties()
	_lay_out()


## The tie line's texts, one per line.
func tie_texts() -> Array[String]:
	var texts: Array[String] = []
	for tie_name: String in ["Tie", "Tie2"]:
		var label: Label = get_node(tie_name)
		if label.visible:
			texts.append(label.text)
	return texts


## What sits across the top edge on the right: a gem with the cost, a check mark, or none.
func show_top(top: Top, cost: int, cost_color: Color) -> void:
	_top = top
	_cost = cost
	_cost_color = cost_color
	(get_node("Gem") as Control).queue_redraw()


func shown_top() -> Top:
	return _top


func medallion_color() -> Color:
	return _medallion_color


## Which marks show, packed from the gem leftwards along the top edge.
func show_marks(ground: bool, drift: bool) -> void:
	(get_node("Ground") as Control).visible = ground
	(get_node("Drift") as Control).visible = drift
	var right := (get_node("Gem") as Control).position.x - MARK_GAP
	var center_y := -GEM_RISE + GEM_SIZE.y / 2
	for mark_name: String in MARK_NAMES:
		var mark: Control = get_node(mark_name)
		if mark.visible:
			mark.position = Vector2(right - MARK_SIZE, center_y - MARK_SIZE / 2)
			right -= MARK_SIZE + MARK_GAP


## The room of the name on the card, in the card's own coordinates.
func name_rect() -> Rect2:
	return Rect2(TEXT_LEFT, _name_top(), TEXT_WIDTH, NAME_HEIGHT)


## The width the name takes on its line, at most TEXT_WIDTH.
func name_width() -> float:
	var font := get_theme_font("font")
	return minf(font.get_string_size(text, 0, -1, NAME_FONT_SIZE).x, TEXT_WIDTH)


## The gem and the visible marks, in the card's own coordinates.
func top_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [(get_node("Gem") as Control).get_rect()]
	for mark_name: String in MARK_NAMES:
		var mark: Control = get_node(mark_name)
		if mark.visible:
			rects.append(mark.get_rect())
	return rects


func _differs(shown: Dictionary, keys: Array[String]) -> bool:
	for key: String in keys:
		if not _shown.has(key) or _shown[key] != shown[key]:
			return true
	return false


## The border, or else the look's outline, which is a thin lighter line along the top edge
## when the look has none.
func _apply_border(style: StyleBoxFlat) -> void:
	if int(_border["width"]) > 0:
		style.set_border_width_all(_border["width"])
		style.border_color = _border["color"]
		return
	var outline: int = _outline["outline_width"]
	style.set_border_width_all(outline)
	style.border_color = _outline["outline"]
	if outline == 0:
		style.border_width_top = SHINE_WIDTH
		style.border_color = (_outline["fill"] as Color).lightened(SHINE_LIGHTEN)


func _color_ties() -> void:
	var labels: Array[Label] = [get_node("Tie") as Label, get_node("Tie2") as Label]
	for index: int in _tie_kinds.size():
		var color := _tie_text_color
		match _tie_kinds[index]:
			TraitTies.PAIR, TraitTies.CLOSED:
				color = EXCLUSIVE_COLOR
			TraitTies.HELD_PARENT:
				color = HELD_PARENT_COLOR
		labels[index].add_theme_color_override("font_color", color)


## The top of the name: the name, the stats and the tie line stand as one block in the
## middle of the card, but never higher than TOP_ROOM.
func _name_top() -> float:
	var block := NAME_HEIGHT + _stats_height() + _tie_lines * TIE_HEIGHT
	return maxf(TOP_ROOM, floorf((SIZE.y - block) / 2))


func _stats_height() -> float:
	if not has_node("Stats"):
		return 0.0
	return STATS_HEIGHT if (get_node("Stats") as RichTextLabel).text != "" else 0.0


func _lay_out() -> void:
	var y := _name_top() + NAME_HEIGHT
	var stats: RichTextLabel = get_node("Stats")
	stats.position = Vector2(TEXT_LEFT, y)
	y += _stats_height()
	for tie_name: String in ["Tie", "Tie2"]:
		var tie: Label = get_node(tie_name)
		tie.position = Vector2(TEXT_LEFT, y)
		y += TIE_HEIGHT
	var style := get_theme_stylebox("normal") as StyleBoxFlat
	if has_theme_stylebox_override("normal") and style != null:
		var name_top := _name_top()
		style.content_margin_top = name_top
		style.content_margin_bottom = SIZE.y - name_top - NAME_HEIGHT


## The icon of the trait's largest positive stat, or of its kind when it has none.
func _medallion_icon(entry: Dictionary) -> Texture2D:
	var stats: Dictionary = entry.get(TraitStats.FIELD, {})
	var best := ""
	for stat: String in stats:
		if int(stats[stat]) > 0 and (best == "" or int(stats[stat]) > int(stats[best])):
			best = stat
	if best != "":
		return StatIcons.texture(best)
	return StatIcons.kind_texture(entry.get("kind", ""))


func _add_layer(layer_name: String, drawer: Callable) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.draw.connect(drawer.bind(layer))
	add_child(layer)
	return layer


func _new_stats(entry: Dictionary) -> RichTextLabel:
	var stats := RichTextLabel.new()
	stats.name = "Stats"
	stats.bbcode_enabled = true
	stats.scroll_active = false
	stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	stats.text = StatIcons.bbcode(entry.get(TraitStats.FIELD, {}), STATS_ICON_SIZE)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("normal_font_size", STATS_FONT_SIZE)
	stats.add_theme_font_override("normal_font", _stats_font())
	stats.size = Vector2(TEXT_WIDTH, STATS_HEIGHT)
	return stats


func _new_tie(tie_name: String) -> Label:
	var tie := Label.new()
	tie.name = tie_name
	tie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tie.clip_text = true
	tie.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tie.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tie.add_theme_font_size_override("font_size", TIE_FONT_SIZE)
	tie.size = Vector2(TEXT_WIDTH, TIE_HEIGHT)
	tie.visible = false
	return tie


func _name_font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = PlanetPalette.THEME.default_font
	font.spacing_glyph = NAME_GLYPH_SPACING
	return font


## The theme's font with narrower spaces, so three changes fit one line of a card.
func _stats_font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = PlanetPalette.THEME.default_font
	font.spacing_space = STATS_SPACE_SPACING
	return font


func _draw_medallion(layer: Control) -> void:
	var radius := MEDALLION_SIZE / 2
	var center := Vector2(MEDALLION_LEFT + radius, SIZE.y / 2)
	layer.draw_circle(center, radius, _medallion_color.darkened(0.35), true, -1.0, true)
	layer.draw_circle(center, radius - MEDALLION_RIM, _medallion_color, true, -1.0, true)
	if _icon != null:
		var half := Vector2.ONE * MEDALLION_ICON_SIZE / 2
		layer.draw_texture_rect(_icon, Rect2(center - half, half * 2), false, ICON_COLOR)
	var rim := radius - MEDALLION_RIM / 2
	if _spark:
		layer.draw_arc(center, rim, 0.0, TAU, 48, SPARK_COLOR, SPARK_RING_WIDTH, true)
	for pip: int in _pips:
		var degrees := 90.0 + (pip - (_pips - 1) / 2.0) * PIP_STEP
		var at := center + Vector2.from_angle(deg_to_rad(degrees)) * rim
		layer.draw_circle(at, PIP_RADIUS, PIP_COLOR, true, -1.0, true)


func _draw_strike(layer: Control) -> void:
	var rect := name_rect()
	var y := rect.get_center().y
	var left := rect.position.x
	layer.draw_line(Vector2(left, y), Vector2(left + name_width(), y), _strike_color, STRIKE_WIDTH)


func _draw_top(gem: Control) -> void:
	var center := gem.size / 2
	match _top:
		Top.COST:
			TraitCard.draw_diamond(gem, center, gem.size / 2, _kind_color)
			var font := PlanetPalette.THEME.default_font
			var baseline := Vector2(0, center.y + font.get_ascent(GEM_FONT_SIZE) / 2 - 2)
			gem.draw_string(
				font,
				baseline,
				str(_cost),
				HORIZONTAL_ALIGNMENT_CENTER,
				gem.size.x,
				GEM_FONT_SIZE,
				_cost_color
			)
		Top.HELD:
			var radius := gem.size.y / 2
			gem.draw_circle(center, radius, PlanetPalette.current()["background"], true, -1.0, true)
			gem.draw_circle(center, radius, CHECK_COLOR, false, 2.0, true)
			var check := PackedVector2Array(
				[
					center + Vector2(-8, 0),
					center + Vector2(-2, 6),
					center + Vector2(9, -7),
				]
			)
			gem.draw_polyline(check, CHECK_COLOR, CHECK_WIDTH, true)


## Called as layer.draw with the layer first: _add_layer binds it after the drawer.
func _draw_mark(mark: Control, drawer: Callable) -> void:
	var background: Color = PlanetPalette.current()["background"]
	mark.draw_circle(mark.size / 2, MARK_SIZE / 2, background, true, -1.0, true)
	drawer.call(mark)
