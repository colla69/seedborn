## The small menu on the field the player picked as a target, with the Spread and Move
## buttons, or the Fight button on a rival's field. It opens above, below or beside the
## field, on the board when it fits there, so it leaves the stat lines and the buttons
## around the board free.
##
##   menu.open_at(field_rect, [board_rect, Rect2(Vector2.ZERO, screen.size)])
extends PanelContainer

## Room between the field and the menu.
const GAP := 8.0


## field and areas are in the coordinates of the menu's parent. The menu stays inside the
## first area where it fits beside the field, else inside the last area.
func open_at(field: Rect2, areas: Array[Rect2]) -> void:
	show()
	size = get_combined_minimum_size()
	position = place(size, field, areas)


## The menu's top left corner: above the field, else below, else right, else left of it,
## the first of these that does not cover the field once moved inside an area. The areas
## are tried in order, all four places in one before the next.
static func place(menu_size: Vector2, field: Rect2, areas: Array[Rect2]) -> Vector2:
	var centered := field.get_center() - menu_size / 2.0
	var candidates: Array[Vector2] = [
		Vector2(centered.x, field.position.y - GAP - menu_size.y),
		Vector2(centered.x, field.end.y + GAP),
		Vector2(field.end.x + GAP, centered.y),
		Vector2(field.position.x - GAP - menu_size.x, centered.y),
	]
	for area: Rect2 in areas:
		if area.size.x < menu_size.x or area.size.y < menu_size.y:
			continue
		for candidate: Vector2 in candidates:
			var inside := _clamp_into(candidate, menu_size, area)
			if not Rect2(inside, menu_size).intersects(field):
				return inside
	return _clamp_into(candidates[0], menu_size, areas.back())


static func _clamp_into(corner: Vector2, menu_size: Vector2, area: Rect2) -> Vector2:
	return Vector2(
		clampf(corner.x, area.position.x, area.end.x - menu_size.x),
		clampf(corner.y, area.position.y, area.end.y - menu_size.y),
	)
