extends "res://tests/test_case.gd"

const StatIcons := preload("res://src/ui/stat_icons.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")


func test_every_stat_has_an_icon_that_loads() -> void:
	for stat: Dictionary in TraitStats.all():
		assert_true(StatIcons.texture(stat["id"]) != null, stat["id"])


func test_every_trait_kind_has_an_icon_that_loads() -> void:
	var kinds: Array = ThreeTreeCard.TREE_KINDS.values() + [ThreeTreeCard.SPARK_KIND]
	for tree: Dictionary in ThreeTrees.trees():
		assert_true(ThreeTreeCard.TREE_KINDS.has(tree["id"]), "a kind for the tree %s" % tree["id"])
	for kind: String in kinds:
		assert_true(StatIcons.kind_texture(kind) != null, kind)


func test_top_bar_icons_load() -> void:
	for file: String in ["year.svg", "points.svg", "survival.svg"]:
		assert_true(load(StatIcons.ICON_DIR + file) is Texture2D, file)


func test_bbcode_puts_rises_before_falls_with_one_icon_per_changed_stat() -> void:
	var text := StatIcons.bbcode({"speed": -2, "toughness": 3, "fertility": 1, "cunning": 0})
	assert_eq(text.count("[img"), 3)
	var fertility := text.find(StatIcons.icon_path("fertility"))
	var toughness := text.find(StatIcons.icon_path("toughness"))
	var speed := text.find(StatIcons.icon_path("speed"))
	assert_true(fertility >= 0 and fertility < toughness and toughness < speed, text)
	assert_true(text.find("+3") < text.find("−2"), text)
	assert_eq(text.find(StatIcons.icon_path("cunning")), -1)


func test_bbcode_tints_each_icon_in_its_stat_color_and_names_it_on_hover() -> void:
	var text := StatIcons.bbcode({"strength": 2})
	assert_eq(
		text,
		(
			'[hint="Strength"][img width=22 height=22 color=#e5533d]'
			+ "res://assets/icons/stat_strength.svg[/img][/hint] +2"
		)
	)
	assert_eq(StatIcons.bbcode({}), "")
