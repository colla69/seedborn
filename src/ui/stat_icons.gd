## The icons of the stats of data/stats.json and of the trait kinds, from assets/icons,
## and a trait's stat changes as BBCode for a RichTextLabel with bbcode_enabled: each
## stat's icon tinted in its color, then the change, such as "[biceps] +2 [sprint] −2".
##
##   label.text = StatIcons.bbcode(entry["stats"])
##   rect.texture = StatIcons.texture("strength")
extends RefCounted

const TraitStats := preload("res://src/evolution/trait_stats.gd")
const ConditionIcons := preload("res://src/ui/condition_icons.gd")

const ICON_DIR := ConditionIcons.ICON_DIR
const ICON_SIZE := ConditionIcons.ICON_SIZE
const KIND_PREFIX := "kind_"


static func texture(stat_id: String) -> Texture2D:
	return load(icon_path(stat_id))


static func kind_texture(kind: String) -> Texture2D:
	return load(kind_icon_path(kind))


## The changes of own_stats, rises first, then falls, each in the order of the stats, and
## each as the stat's tinted icon and its signed change: "[icon] +2 [icon] −2". Empty when
## there are none. icon_size is the side of an icon in pixels.
static func bbcode(own_stats: Dictionary, icon_size: int = ICON_SIZE) -> String:
	var rises: Array[String] = []
	var falls: Array[String] = []
	for stat: Dictionary in TraitStats.all():
		var change := int(own_stats.get(stat["id"], 0))
		if change > 0:
			rises.append("%s +%d" % [_icon(stat, icon_size), change])
		elif change < 0:
			falls.append("%s %s%d" % [_icon(stat, icon_size), TraitStats.MINUS, -change])
	rises.append_array(falls)
	return " ".join(rises)


static func icon_path(stat_id: String) -> String:
	for stat: Dictionary in TraitStats.all():
		if stat["id"] == stat_id:
			return ICON_DIR + String(stat["icon"])
	return ""


static func kind_icon_path(kind: String) -> String:
	return "%s%s%s.svg" % [ICON_DIR, KIND_PREFIX, kind]


## The name of a trait kind, such as "Sense", to name its icon on hover.
static func kind_name(kind: String) -> String:
	return ConditionIcons.name_of(kind)


static func _icon(stat: Dictionary, icon_size: int) -> String:
	return ConditionIcons.hinted(
		(
			"[img width=%d height=%d color=#%s]%s[/img]"
			% [icon_size, icon_size, Color(stat["color"]).to_html(false), ICON_DIR + stat["icon"]]
		),
		stat["name"]
	)
