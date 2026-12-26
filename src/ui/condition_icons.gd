## Writes the planet's conditions as BBCode for a RichTextLabel with bbcode_enabled: an
## icon from assets/icons for each dial, liquid and material, tinted with its color, and
## only the numbers as text. Icons read faster than words on a phone and take less room.
##
##   label.text = ConditionIcons.requires({"light": {"min": 2}})  # [sun] 2–4
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

const ICON_DIR := "res://assets/icons/"
## About the height of the theme's text, 19 to 22 px.
const ICON_SIZE := 22
const DIAL_COLORS := {
	"temperature": Color("e4572e"),
	"light": Color("f3c623"),
	"gravity": Color("8e6c8a"),
	"radiation": Color("6bd425"),
	"atmosphere": Color("4ea5d9"),
}
const LIQUID_COLORS := {
	"water": Color("2e86de"),
	"ammonia": Color("b8e986"),
	"methane": Color("9b59b6"),
	"molten_rock": Color("ff6b1a"),
	"none": Color("8a8a8a"),
}
## Names on hover that the id alone does not give.
const NAMES := {"none": "No liquid"}
## Materials, and chemistries named after them, keep the icons' own white.
const PLAIN_COLOR := Color.WHITE


## What a "requires" object asks for, such as the planet needs of a three-tree trait:
## "[sun] 2–4 [drop]".
static func requires(requires_object: Dictionary) -> String:
	var parts: Array[String] = []
	for dial: String in requires_object:
		if dial == Conditions.ANY_OF:
			var options: Array[String] = []
			for option: Dictionary in requires_object[dial]:
				options.append(requires(option))
			parts.append(" or ".join(options))
		else:
			parts.append(condition(dial, requires_object[dial]))
	return " ".join(parts)


## One condition of a "requires" object: "[sun] 2–4" for a level dial, and the icons of
## the allowed liquids, materials or chemistries, such as "[iron] or [copper]".
static func condition(dial: String, condition_object: Dictionary) -> String:
	if dial == Planet.LIQUID_DIAL:
		return _icons(condition_object["in"], " or ")
	if dial == Planet.GEOLOGY_DIAL or dial == Conditions.CHEMISTRY_DIAL:
		return _icons(condition_object["any"], " or ")
	var low: int = condition_object.get("min", Planet.LEVEL_MIN)
	var high: int = condition_object.get("max", Planet.LEVEL_MAX)
	var levels := str(low) if low == high else "%d–%d" % [low, high]
	return "%s %s" % [icon(dial), levels]


## A dial's value on a planet or region: "[sun] 3", the liquid's icon, or one icon for
## each material of the geology.
static func value(dial: String, dial_value: Variant) -> String:
	if dial == Planet.LIQUID_DIAL:
		return icon(dial_value)
	if dial == Planet.GEOLOGY_DIAL:
		return _icons(dial_value, " ")
	return "%s %d" % [icon(dial), dial_value]


## An event's dial modifiers, such as "[sun] -1 [radioactive] +2".
static func changes(modifiers: Dictionary) -> String:
	var parts: Array[String] = []
	for dial: String in modifiers:
		parts.append("%s %+d" % [icon(dial), int(modifiers[dial])])
	return " ".join(parts)


## The tinted icon of a dial, liquid or material id, which names itself when the mouse
## rests on it.
static func icon(id: String) -> String:
	return hinted(
		(
			"[img width=%d height=%d color=#%s]%s[/img]"
			% [ICON_SIZE, ICON_SIZE, color(id).to_html(false), icon_path(id)]
		),
		name_of(id)
	)


## BBCode that shows hint when the mouse rests on it. A phone has no mouse, so it shows
## nothing there.
static func hinted(bbcode: String, hint: String) -> String:
	return '[hint="%s"]%s[/hint]' % [hint, bbcode]


## The name of a dial, liquid or material id, such as "Molten rock" for "molten_rock".
static func name_of(id: String) -> String:
	if NAMES.has(id):
		return NAMES[id]
	var words := id.replace("_", " ")
	return words.left(1).to_upper() + words.substr(1)


static func icon_path(id: String) -> String:
	return "%s%s.svg" % [ICON_DIR, id]


static func color(id: String) -> Color:
	return DIAL_COLORS.get(id, LIQUID_COLORS.get(id, PLAIN_COLOR))


static func _icons(ids: Array, separator: String) -> String:
	var parts: Array[String] = []
	for id: String in ids:
		parts.append(icon(id))
	return separator.join(parts)
