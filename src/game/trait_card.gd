## The card of the tapped trait on the tree's sheet, "The trait card" in research/concept.md:
## a frame and gem in the colour of the trait's kind, the kind's icon large and the name,
## the description as a journal note in Outfit light, a chip per stat with the species' value now
## and after and its upkeep, the lifespan now and after when the trait changes it, the
## lines on what the trait does, with the kind of step first and what a reshape loses in
## red, the needs or, on a reshaped-away trait, what reshaped it, a link to each trait it is
## tied to, and the Evolve button with its cost in a gem. Evolving the Spark of Mind plays
## a burst: the icon grows and glows. The tree screen decides which buttons show; the card
## fills them in and draws everything else.
##
##   card.frame = sheet_style
##   card.link_pressed.connect(_on_node_pressed)
##   card.show_trait(game, entry)
##   card.burst().finished.connect(_show_tree)
extends VBoxContainer

## A link to a tied trait was tapped: an opposite, or a parent of a fusion.
signal link_pressed(trait_id: String)

enum Glyph { THRIVES, OPENS, LEADS, CLOSES }

const GameState := preload("res://src/game/game_state.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const Bond := preload("res://src/game/bond.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const Forms := preload("res://src/game/forms.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")
const TraitTies := preload("res://src/game/trait_ties.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TideBox := preload("res://src/ui/tide_box.gd")

## The frame and gem of a trait, by its kind.
const KIND_COLORS := {
	"body": Color("e07a5f"),
	"sense": Color("6fb7ff"),
	"metabolism": Color("8fd16a"),
	"origin": Color("f2c14e"),
}
const DEFAULT_KIND_COLOR := Color("c9c9c9")
const FRAME_WIDTH := 4
## A rare trait's frame runs to this colour and back, slowly.
const SHIMMER_COLOR := Color("fff4d6")
const SHIMMER_SECONDS := 1.2
const ICON_SIZE := 96.0
const CHIP_ICON_SIZE := 24.0
const CHIP_MARGIN := 6
const RISE_COLOR := Color("9be38a")
const FALL_COLOR := Color("ff7b6b")
const WARNING_COLOR := FALL_COLOR
const LINE_GLYPH_SIZE := 24.0
const NOTE_COLOR := Color("d8cfbd")
const THRIVES_TEXT := "Thrives in %s"
const OPENS_TEXT := "Opens %s"
const CLOSES_TEXT := "Closes while you hold it: %s"
const GROWS_TEXT := "Grows: adds %s to the body"
const SPARK_TEXT := "Wakes the mind: ends chapter 1"
const RESHAPES_TEXT := "Reshapes: %s becomes %s"
const FUSES_TEXT := "Fuses: %s and %s"
const LOSES_STAT_TEXT := TraitStats.MINUS + "%d %s"
const LOSES_GUARD_TEXT := "No longer sends the %s fleeing"
const UPKEEP_TEXT := "Upkeep +%d"
const RESHAPED_INTO_TEXT := "Reshaped into %s"
const DRIFT_TEXT := "Fading: lost in %d skips. Live where it counts, or evolve from it."
const EVOLVE_TEXT := "Evolve"
# The arrow between them is drawn, as on the chips.
const LIFESPAN_NOW_TEXT := "Lifespan %s"
const LIFESPAN_AFTER_TEXT := "%s years"
# Not ✓ and ✗: the default font lacks them, and the web build has no system font to fall
# back on.
const MET_MARK := "√"
const UNMET_MARK := "×"
const BURST_SECONDS := 1.2
## The icon's size and brightness at the height of the burst.
const BURST_SCALE := 1.35
const BURST_GLOW := Color(2.2, 2.2, 1.8)
## Dark, since BURST_GLOW brightens it with the icon: it shows as gold.
const GLOW_COLOR := Color("735a24")
## The light behind the icon is this many times as wide as the icon is high.
const GLOW_WIDTH := 2.2
const GEM_SIZE := Vector2(40, 52)
## The cost gem on the Evolve button.
const COST_GEM_SIZE := Vector2(76, 76)
const COST_GEM_FONT_SIZE := 22
const COST_TEXT_COLOR := Color("1e2229")
## A link to a tied trait: the issue asks for 72 px at least, and every button on a phone
## screen is 88 px high, so the links are too.
const LINK_HEIGHT := 88.0

## The sheet's panel style, whose line is the card's frame.
var frame: TideBox
var _kind_color := DEFAULT_KIND_COLOR
var _shimmer: Tween
var _burst: Tween
## The soft light behind the icon, seen only during the burst.
var _glow := Control.new()
var _palette: Dictionary
var _cost := 0
var _cost_color := COST_TEXT_COLOR

@onready var _gem: Control = %Gem
@onready var _icon: TextureRect = %KindIcon
@onready var _title: Label = %Title
@onready var _body: VBoxContainer = %Body
@onready var _evolve_button: Button = %UnlockButton


func _ready() -> void:
	_gem.draw.connect(_draw_gem)
	_glow.name = "Glow"
	_glow.draw.connect(_draw_glow.bind(_light_texture()))
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.show_behind_parent = true
	_glow.modulate.a = 0.0
	_icon.add_child(_glow)
	_palette = PlanetPalette.current()
	_evolve_button.text = EVOLVE_TEXT
	_evolve_button.theme_type_variation = PlanetPalette.ACTION_TYPE
	var cost_gem := Control.new()
	cost_gem.name = "CostGem"
	cost_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_gem.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	cost_gem.custom_minimum_size = COST_GEM_SIZE
	cost_gem.offset_left = -COST_GEM_SIZE.x - 8
	cost_gem.offset_right = -8
	cost_gem.offset_top = -COST_GEM_SIZE.y / 2
	cost_gem.offset_bottom = COST_GEM_SIZE.y / 2
	cost_gem.draw.connect(_draw_cost_gem.bind(cost_gem))
	_evolve_button.add_child(cost_gem)


## Fills the card with the trait of entry, in game.
func show_trait(game: RefCounted, entry: Dictionary) -> void:
	var id: String = entry["id"]
	_kind_color = KIND_COLORS.get(entry["kind"], DEFAULT_KIND_COLOR)
	_show_frame(entry.get(SkillTree.RARE, false))
	_icon.texture = StatIcons.kind_texture(entry["kind"])
	_icon.tooltip_text = StatIcons.kind_name(entry["kind"])
	_icon.self_modulate = _kind_color
	_title.text = entry["name"]
	_clear_body()
	_body.add_child(_note(entry["description"]))
	if game.drift.warned(id):
		_body.add_child(_line_label(DRIFT_TEXT % game.drift.skips_left(), WARNING_COLOR))
	var chip_values := chips(game, entry)
	var upkeep := int(entry.get(TraitCatalog.UPKEEP, 0))
	if not chip_values.is_empty() or upkeep > 0:
		_body.add_child(_chip_flow(chip_values, upkeep))
	var span := lifespans(game, entry)
	if span["now"] != span["after"]:
		_body.add_child(_lifespan_row(span))
	for line: Dictionary in does(game, id):
		_body.add_child(_does_row(line))
	_body.add_child(_needs(game, entry))
	_add_links(game, id)
	_cost = game.cost(id) if can_still_evolve(game, id) else 0
	_cost_color = FALL_COLOR if game.evolution_points < _cost else COST_TEXT_COLOR
	(_evolve_button.get_node("CostGem") as Control).queue_redraw()
	_gem.queue_redraw()


func clear() -> void:
	_title.text = ""
	_icon.texture = null
	_clear_body()
	_show_frame(false)


## Plays the burst on the icon: it grows and glows for BURST_SECONDS. Connect to the
## returned tween's finished to show the card again afterwards.
func burst() -> Tween:
	if _burst != null:
		_burst.kill()
	_icon.pivot_offset = _icon.size / 2
	_glow.size = Vector2.ONE * _icon.size.y * GLOW_WIDTH
	_glow.position = (_icon.size - _glow.size) / 2
	_burst = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var half := BURST_SECONDS / 2
	_burst.tween_property(_icon, "scale", Vector2.ONE * BURST_SCALE, half)
	_burst.tween_property(_icon, "modulate", BURST_GLOW, half)
	_burst.tween_property(_glow, "modulate:a", 1.0, half)
	_burst.chain().tween_property(_icon, "scale", Vector2.ONE, half)
	_burst.tween_property(_icon, "modulate", Color.WHITE, half)
	_burst.tween_property(_glow, "modulate:a", 0.0, half)
	return _burst


func is_bursting() -> bool:
	return _burst != null and _burst.is_running()


func is_shimmering() -> bool:
	return _shimmer != null and _shimmer.is_running()


## Lays the card out at width now, since the sheet sizes itself before the containers have
## placed it, and returns the height its scrolling body takes.
func body_height(width: float) -> float:
	size.x = width
	_lay_out(self)
	return _body.get_combined_minimum_size().y


## Every text the card shows, one per line, for tests and for finding the longest card.
func all_text() -> String:
	var texts: Array[String] = [_title.text]
	_collect_text(_body, texts)
	return "\n".join(texts)


## The cost shown in the Evolve button's gem, and its colour: red when the points fall
## short. 0 on a trait the species holds or can no longer evolve.
func shown_cost() -> int:
	return _cost


func shown_cost_color() -> Color:
	return _cost_color


## True when the species neither holds the trait nor has it closed: the card
## shows the Evolve button, greyed out while a need is missing.
static func can_still_evolve(game: RefCounted, trait_id: String) -> bool:
	var state: GameState.NodeState = game.node_state(trait_id)
	return state != GameState.NodeState.UNLOCKED and state != GameState.NodeState.CLOSED


## One chip per stat the trait changes, in the order of the stats, as {"id", "name",
## "now", "after"}: the species' value without the trait and with it. For a trait the
## species holds, "now" is without it, so the chip shows the change it made. "after" leaves
## out the trait a reshape step reshapes away.
static func chips(game: RefCounted, entry: Dictionary) -> Array[Dictionary]:
	var own: Dictionary = entry.get(TraitStats.FIELD, {})
	var now := TraitStats.of(_active_traits(game, entry["id"], false))
	var after := TraitStats.of(_active_traits(game, entry["id"], true))
	var found: Array[Dictionary] = []
	for stat: Dictionary in TraitStats.all():
		if int(own.get(stat["id"], 0)) != 0:
			(
				found
				. append(
					{
						"id": stat["id"],
						"name": stat["name"],
						"now": now[stat["id"]],
						"after": after[stat["id"]],
					}
				)
			)
	return found


## The species' lifespan in years as the game shows it, rounded, without the trait and
## with it, as {"now", "after"}, with the bonds' bonuses in both, like chips().
static func lifespans(game: RefCounted, entry: Dictionary) -> Dictionary:
	var bonuses := Bond.species_bonuses(game)
	var now := TraitStats.of(_active_traits(game, entry["id"], false))
	var after := TraitStats.of(_active_traits(game, entry["id"], true))
	return {
		"now": Lifespan.rounded(Lifespan.years(_with_bonuses(now, bonuses))),
		"after": Lifespan.rounded(Lifespan.years(_with_bonuses(after, bonuses))),
	}


## The species' active traits as tree entries, see Forms, with the trait or without it.
static func _active_traits(game: RefCounted, trait_id: String, with_it: bool) -> Array:
	var held: Array = game.unlocked.filter(func(id: String) -> bool: return id != trait_id)
	if with_it:
		held.append(trait_id)
	return Forms.active_ids(game, held).map(
		func(id: String) -> Dictionary: return game.tree_index.entry(game.tree, id)
	)


static func _with_bonuses(stats: Dictionary, bonuses: Array[Dictionary]) -> Dictionary:
	for bonus: Dictionary in bonuses:
		stats[bonus["stat"]] += Bond.BONUS
	return stats


## What the trait would do, as lines {"glyph", "text", "warning"}: the kind of step, the
## lands it thrives in, the closed land it opens, the traits it closes while held, and what
## a reshape step loses. Only for a trait the species could still evolve. No line for the
## traits it leads to: the tree already shows them.
static func does(game: RefCounted, trait_id: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not can_still_evolve(game, trait_id):
		return lines
	var entry: Dictionary = game.tree_index.entry(game.tree, trait_id)
	lines.append(_does_line(Glyph.LEADS, step_text(game, entry)))
	var lands: Array[String] = []
	for change: Dictionary in TraitWorth.fit_changes(game, trait_id):
		var land: String = game.biome_name(game.region_map.regions[change["region_id"]]["biome"])
		if change["with"] > change["now"] and not lands.has(land):
			lands.append(land)
	if not lands.is_empty():
		lines.append(_does_line(Glyph.THRIVES, THRIVES_TEXT % ", ".join(lands)))
	var ground: Array[String] = game.opens_ground(trait_id)
	if not ground.is_empty():
		lines.append(_does_line(Glyph.OPENS, OPENS_TEXT % ", ".join(ground)))
	var closing: Array[String] = game.closes(trait_id)
	if not closing.is_empty():
		lines.append(_does_line(Glyph.CLOSES, CLOSES_TEXT % ", ".join(closing), true))
	for loss: String in losses(game, entry):
		lines.append(_does_line(Glyph.CLOSES, loss, true))
	return lines


## Which kind of step the trait is: a fusion of its two parents, a reshape of one parent,
## or a grow step that adds it beside them. The Spark of Mind adds nothing to the body: it
## ends the chapter.
static func step_text(game: RefCounted, entry: Dictionary) -> String:
	if entry["id"] == TraitCatalog.SPARK_ID:
		return SPARK_TEXT
	if Forms.is_fusion(entry):
		var parents: Array = entry["after"]
		return FUSES_TEXT % [_name_of(game, parents[0]), _name_of(game, parents[1])]
	if entry.get(TraitCatalog.STEP, TraitCatalog.GROW) == TraitCatalog.RESHAPE:
		return RESHAPES_TEXT % [_name_of(game, entry[TraitCatalog.RESHAPES]), entry["name"]]
	return GROWS_TEXT % entry["name"]


## What a reshape step takes from the species, in the order of the stats and then of the
## predators: each stat the reshaped trait raised by more than the new trait does, by the
## difference, and each predator it guarded against that no trait active after the step
## guards against. Empty for any other step, and when the species does not hold the
## reshaped trait active: then the step takes nothing it has. The lands it opened stay open.
static func losses(game: RefCounted, entry: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var reshaped_id: String = entry.get(TraitCatalog.RESHAPES, "")
	if reshaped_id == "" or not game.active_ids().has(reshaped_id):
		return found
	var reshaped: Dictionary = game.tree_index.entry(game.tree, reshaped_id)
	var old_stats: Dictionary = reshaped.get(TraitStats.FIELD, {})
	var new_stats: Dictionary = entry.get(TraitStats.FIELD, {})
	for stat: Dictionary in TraitStats.all():
		var lost := int(old_stats.get(stat["id"], 0)) - maxi(0, int(new_stats.get(stat["id"], 0)))
		if lost > 0:
			found.append(LOSES_STAT_TEXT % [lost, str(stat["name"]).to_lower()])
	var after_ids := Forms.active_ids(game, game.unlocked + [entry["id"]])
	for kind: Dictionary in game.predator_kinds.values():
		var guards: Array = TraitEffects.protectors(game.tree, kind)
		var still_guarded := after_ids.any(func(id: String) -> bool: return guards.has(id))
		if guards.has(reshaped_id) and not still_guarded:
			found.append(LOSES_GUARD_TEXT % kind["name"])
	return found


static func _name_of(game: RefCounted, trait_id: String) -> String:
	return game.tree_index.entry(game.tree, trait_id).get("name", trait_id)


static func _does_line(glyph: Glyph, text: String, warning: bool = false) -> Dictionary:
	return {"glyph": glyph, "text": text, "warning": warning}


func _show_frame(rare: bool) -> void:
	if _shimmer != null:
		_shimmer.kill()
		_shimmer = null
	if frame == null:
		return
	frame.line_width = FRAME_WIDTH
	frame.line = _kind_color
	if rare:
		_shimmer = create_tween().set_loops()
		_shimmer.tween_property(frame, "line", SHIMMER_COLOR, SHIMMER_SECONDS)
		_shimmer.tween_property(frame, "line", _kind_color, SHIMMER_SECONDS)


func _clear_body() -> void:
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _note(text: String) -> Label:
	var note := _line_label(text, NOTE_COLOR)
	note.name = "Note"
	note.add_theme_font_override("font", PlanetPalette.light_font())
	return note


## Under a heading, a button for each trait the trait is tied to, which opens that trait.
func _add_links(game: RefCounted, trait_id: String) -> void:
	for group: Dictionary in TraitTies.link_groups(game, trait_id):
		_body.add_child(_line_label(group["heading"], Color.WHITE))
		for other: String in group["ids"]:
			var link := Button.new()
			link.name = "Link_%s" % other
			link.text = TraitTies.link_text(game, other)
			link.custom_minimum_size.y = LINK_HEIGHT
			link.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			link.pressed.connect(link_pressed.emit.bind(other))
			_body.add_child(link)


func _line_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", color)
	return label


## The stat chips, and a chip for the upkeep when it is above 0.
func _chip_flow(values: Array[Dictionary], upkeep: int) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "Chips"
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for value: Dictionary in values:
		flow.add_child(_chip(value))
	if upkeep > 0:
		var chip := _chip_panel("Upkeep")
		chip.add_child(_chip_text(UPKEEP_TEXT % upkeep, WARNING_COLOR))
		flow.add_child(chip)
	return flow


## "[icon] Strength 4 → 6" on a rounded chip, green when the stat rises, red when it falls.
func _chip(value: Dictionary) -> PanelContainer:
	var color := RISE_COLOR if value["after"] >= value["now"] else FALL_COLOR
	var chip := _chip_panel(value["id"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	var icon := TextureRect.new()
	icon.texture = StatIcons.texture(value["id"])
	icon.tooltip_text = value["name"]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * CHIP_ICON_SIZE
	icon.self_modulate = _stat_color(value["id"])
	row.add_child(icon)
	var now := _chip_text("%s %d" % [value["name"], value["now"]], color)
	now.name = "Now"
	row.add_child(now)
	row.add_child(_glyph(Glyph.LEADS, color))
	var after := _chip_text(str(value["after"]), color)
	after.name = "After"
	row.add_child(after)
	return chip


func _chip_panel(chip_name: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = chip_name
	var style := PlanetPalette.box(
		_palette["glass"], _palette["foam"], PlanetPalette.BUTTON_RADIUS, CHIP_MARGIN
	)
	style.content_margin_left = 10
	style.content_margin_right = 12
	chip.add_theme_stylebox_override("panel", style)
	return chip


## "Lifespan 40 → 63 years", span as lifespans() gives it.
func _lifespan_row(span: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Lifespan"
	row.add_theme_constant_override("separation", 6)
	var now := _chip_text(LIFESPAN_NOW_TEXT % GameState.grouped(span["now"]), Color.WHITE)
	now.name = "Now"
	row.add_child(now)
	row.add_child(_glyph(Glyph.LEADS, Color.WHITE))
	var after := _chip_text(LIFESPAN_AFTER_TEXT % GameState.grouped(span["after"]), Color.WHITE)
	after.name = "After"
	row.add_child(after)
	return row


func _chip_text(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label


func _does_row(line: Dictionary) -> HBoxContainer:
	var color := WARNING_COLOR if line["warning"] else Color.WHITE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var glyph := _glyph(line["glyph"], color)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(glyph)
	row.add_child(_line_label(line["text"], color))
	return row


## The condition icons the trait needs, and a line with √ or × per requirement; for a trait
## the species holds or can no longer evolve, why it cannot be evolved, or the trait that
## reshaped it away.
func _needs(game: RefCounted, entry: Dictionary) -> RichTextLabel:
	var id: String = entry["id"]
	var lines: Array[String] = []
	var requires: Dictionary = entry["requires"]
	if not requires.is_empty():
		lines.append("Needs %s" % ConditionIcons.requires(requires))
	var reshaper: String = game.reshaped_by(id)
	if reshaper != "":
		lines.append(RESHAPED_INTO_TEXT % _name_of(game, reshaper))
	elif game.unlocked.has(id):
		lines.append(game.can_unlock(id))
	else:
		for requirement: Dictionary in game.requirements(id):
			# The Evolve button's gem shows the cost.
			if requirement.has(GameState.POINTS_REQUIREMENT):
				continue
			var mark := MET_MARK if requirement["met"] else UNMET_MARK
			lines.append("%s %s" % [mark, requirement["text"]])
	var needs := RichTextLabel.new()
	needs.name = "Needs"
	needs.bbcode_enabled = true
	needs.fit_content = true
	needs.scroll_active = false
	needs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	needs.text = "\n".join(lines)
	needs.visible = not lines.is_empty()
	return needs


## A small drawn icon of a line of the card: a sprout for the lands it thrives in, the
## map's ground hex for land it opens, an arrow from a value now to the value after, a
## cross for what it closes.
func _glyph(glyph: Glyph, color: Color) -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2.ONE * LINE_GLYPH_SIZE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(_draw_glyph.bind(mark, glyph, color))
	return mark


func _draw_glyph(mark: Control, glyph: Glyph, color: Color) -> void:
	var center := mark.size / 2
	var radius := LINE_GLYPH_SIZE * 0.4
	match glyph:
		Glyph.THRIVES:
			mark.draw_line(
				center + Vector2(0, radius), center + Vector2(0, -radius / 3), RISE_COLOR, 3
			)
			mark.draw_circle(center + Vector2(-radius / 2, -radius / 2), radius / 2, RISE_COLOR)
			mark.draw_circle(center + Vector2(radius / 2, -radius / 1.5), radius / 2, RISE_COLOR)
		Glyph.OPENS:
			var corners := PackedVector2Array()
			for corner: int in 6:
				var angle := deg_to_rad(60.0 * corner - 90.0)
				corners.append(center + Vector2(cos(angle), sin(angle)) * radius)
			mark.draw_colored_polygon(corners, Color("ffe14d"))
		Glyph.LEADS:
			var tip := center + Vector2(radius, 0)
			mark.draw_line(center - Vector2(radius, 0), tip, color, 3)
			mark.draw_line(tip, tip + Vector2(-radius / 1.5, -radius / 1.5), color, 3)
			mark.draw_line(tip, tip + Vector2(-radius / 1.5, radius / 1.5), color, 3)
		Glyph.CLOSES:
			mark.draw_line(center - Vector2.ONE * radius, center + Vector2.ONE * radius, color, 3)
			mark.draw_line(
				center + Vector2(radius, -radius), center + Vector2(-radius, radius), color, 3
			)


func _draw_gem() -> void:
	draw_diamond(_gem, _gem.size / 2, GEM_SIZE / 2, _kind_color)


## A cut gem in the colour, with a light facet on its upper left. The tree cards draw their
## cost in one too.
static func draw_diamond(target: Control, center: Vector2, half: Vector2, color: Color) -> void:
	var top := center - Vector2(0, half.y)
	var right := center + Vector2(half.x, 0)
	var bottom := center + Vector2(0, half.y)
	var left := center - Vector2(half.x, 0)
	target.draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), color)
	target.draw_colored_polygon(PackedVector2Array([top, center, left]), color.lightened(0.45))
	target.draw_colored_polygon(PackedVector2Array([bottom, center, right]), color.darkened(0.3))


func _draw_cost_gem(gem: Control) -> void:
	var center := gem.size / 2
	draw_diamond(gem, center, gem.size / 2, _kind_color)
	var font := get_theme_default_font()
	var text := str(_cost)
	var baseline := Vector2(0, center.y + font.get_ascent(COST_GEM_FONT_SIZE) / 2 - 2)
	gem.draw_string(
		font,
		baseline,
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		gem.size.x,
		COST_GEM_FONT_SIZE,
		_cost_color
	)


func _draw_glow(light: Texture2D) -> void:
	_glow.draw_texture_rect(light, Rect2(Vector2.ZERO, _glow.size), false)


## A round light, full in the middle and gone at the edge.
func _light_texture() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, GLOW_COLOR)
	fade.set_color(1, Color(GLOW_COLOR, 0.0))
	var light := GradientTexture2D.new()
	light.gradient = fade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	return light


func _stat_color(stat_id: String) -> Color:
	for stat: Dictionary in TraitStats.all():
		if stat["id"] == stat_id:
			return Color(stat["color"])
	return Color.WHITE


## Sorts container and the containers in it now, so autowrapped labels get their width,
## then has every control measure its height at that width again.
func _lay_out(container: Container) -> void:
	container.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child: Node in container.get_children():
		if child is Container:
			_lay_out(child)
		else:
			(child as Control).update_minimum_size()
	container.update_minimum_size()
	container.notification(Container.NOTIFICATION_SORT_CHILDREN)


func _collect_text(node: Node, texts: Array[String]) -> void:
	if node is Label:
		texts.append((node as Label).text)
	elif node is RichTextLabel:
		texts.append((node as RichTextLabel).get_parsed_text())
	elif node is Button:
		texts.append((node as Button).text)
	for child: Node in node.get_children():
		_collect_text(child, texts)
