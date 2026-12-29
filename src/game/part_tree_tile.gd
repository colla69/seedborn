## A tile of the part-tree screen, src/game/part_tree_screen.gd: a button for a trait the
## open part can grow, with its picture over its name. The tile keeps its entry in the meta
## "entry", and its picture at "Column/Picture".
##
##   var tile := PartTreeTile.of(entry, picture)
##   tile.pressed.connect(try_on.bind(entry["id"]))
extends RefCounted

const SIZE := Vector2(193, 168)
const PICTURE_HEIGHT := 112.0
const MARGIN := 8
const ENTRY_META := &"entry"


## The tile of entry, a choice of PartTreeRules.tree_entries(), showing picture.
static func of(entry: Dictionary, picture: Texture2D) -> Button:
	var button := Button.new()
	button.name = entry["id"]
	button.toggle_mode = true
	button.custom_minimum_size = SIZE
	var column := VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGIN
	)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var shown := TextureRect.new()
	shown.name = "Picture"
	shown.custom_minimum_size.y = PICTURE_HEIGHT
	shown.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.texture = picture
	column.add_child(shown)
	var name_label := Label.new()
	name_label.text = entry["name"]
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)
	button.set_meta(ENTRY_META, entry)
	return button
