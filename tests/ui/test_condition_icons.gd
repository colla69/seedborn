extends "res://tests/test_case.gd"

const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const Planet := preload("res://src/world/planet.gd")


func test_every_dial_liquid_and_material_has_an_icon_that_loads() -> void:
	var ids: Array[String] = []
	ids.append_array(Planet.LEVEL_DIALS)
	ids.append_array(Planet.LIQUIDS)
	ids.append_array(Planet.MATERIALS)
	for id: String in ids:
		var texture := load(ConditionIcons.icon_path(id)) as Texture2D
		assert_true(texture != null, "icon for %s" % id)


func test_a_level_condition_gives_the_dial_icon_and_its_range() -> void:
	var text := ConditionIcons.condition("light", {"min": 2})
	assert_eq(text, "%s 2–4" % _icon("light", "f3c623"))
	assert_eq(
		ConditionIcons.condition("gravity", {"max": 1}), "%s 0–1" % _icon("gravity", "8e6c8a")
	)
	assert_eq(
		ConditionIcons.condition("radiation", {"min": 3, "max": 3}),
		"%s 3" % _icon("radiation", "6bd425")
	)


func test_a_liquid_condition_gives_the_liquid_icons_in_their_colors() -> void:
	var text := ConditionIcons.condition("liquid", {"in": ["water", "ammonia"]})
	assert_eq(text, "%s or %s" % [_icon("water", "2e86de"), _icon("ammonia", "b8e986")])


func test_a_geology_condition_gives_the_material_icons() -> void:
	var text := ConditionIcons.condition("geology", {"any": ["iron", "copper"]})
	assert_eq(text, "%s or %s" % [_icon("iron", "ffffff"), _icon("copper", "ffffff")])


func test_a_chemistry_condition_gives_the_icon_of_its_material() -> void:
	var text := ConditionIcons.condition("chemistry", {"any": ["silicon"]})
	assert_eq(text, _icon("silicon", "ffffff"))


func test_requires_joins_conditions_and_any_of_options() -> void:
	var requires := {
		"light": {"min": 2},
		"any_of": [{"liquid": {"in": ["water"]}}, {"geology": {"any": ["iron"]}}],
	}
	var expected := (
		"%s 2–4 %s or %s"
		% [_icon("light", "f3c623"), _icon("water", "2e86de"), _icon("iron", "ffffff")]
	)
	assert_eq(ConditionIcons.requires(requires), expected)


func test_values_and_changes_show_numbers_beside_the_icons() -> void:
	assert_eq(ConditionIcons.value("temperature", 3), "%s 3" % _icon("temperature", "e4572e"))
	assert_eq(ConditionIcons.value("liquid", "methane"), _icon("methane", "9b59b6"))
	assert_eq(
		ConditionIcons.value("geology", ["iron", "sulfur"]),
		"%s %s" % [_icon("iron", "ffffff"), _icon("sulfur", "ffffff")]
	)
	assert_eq(
		ConditionIcons.changes({"light": -1, "radiation": 2}),
		"%s -1 %s +2" % [_icon("light", "f3c623"), _icon("radiation", "6bd425")]
	)


func test_the_icons_show_in_a_rich_text_label() -> void:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = ConditionIcons.changes({"light": -1})
	assert_eq(label.get_parsed_text().strip_edges(), "-1")
	label.free()


func test_each_icon_names_itself_on_hover() -> void:
	assert_eq(
		ConditionIcons.icon("temperature"),
		'[hint="Temperature"]%s[/hint]' % _img("temperature", "e4572e")
	)
	assert_eq(
		ConditionIcons.icon("molten_rock"),
		'[hint="Molten rock"]%s[/hint]' % _img("molten_rock", "ff6b1a")
	)
	assert_eq(ConditionIcons.name_of("none"), "No liquid")
	var text := ConditionIcons.requires({"light": {"min": 2}, "liquid": {"in": ["water", "none"]}})
	assert_eq(text.count("[hint="), text.count("[img"))
	assert_eq(text.count("[hint="), 3)


func _icon(id: String, color: String) -> String:
	return '[hint="%s"]%s[/hint]' % [ConditionIcons.name_of(id), _img(id, color)]


func _img(id: String, color: String) -> String:
	return "[img width=22 height=22 color=#%s]res://assets/icons/%s.svg[/img]" % [color, id]
