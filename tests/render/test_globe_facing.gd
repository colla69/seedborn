extends "res://tests/test_case.gd"

const GlobeFacing := preload("res://src/render/globe_facing.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")


## The point on the unit sphere where the globe's shader draws spot, by the shader's own
## formula: u = atan(x, z) / TAU + 0.5 around, v = acos(y) / PI down.
static func _sphere_point(spot: Vector2) -> Vector3:
	var around := (spot.x / MapPlane.map_width() - 0.5) * TAU
	var down := (spot.y - MapPlane.POLE_Y) / MapPlane.sheet_height() * PI
	return Vector3(sin(down) * sin(around), cos(down), sin(down) * cos(around))


func test_the_turn_toward_a_hex_puts_its_point_in_front_of_the_camera() -> void:
	for id: int in [0, 5, RegionMap.columns + 3, RegionMap.columns * RegionMap.rows - 1]:
		var spot := MapPlane.hex_center(id)
		var turned := GlobeFacing.basis(GlobeFacing.turn_toward(spot)) * _sphere_point(spot)
		assert_true(
			turned.is_equal_approx(Vector3.BACK), "hex %d faces the player: %s" % [id, turned]
		)


func test_every_hex_turned_toward_is_the_hex_facing_the_player() -> void:
	for id: int in RegionMap.columns * RegionMap.rows:
		var turn := GlobeFacing.turn_toward(MapPlane.hex_center(id))
		assert_eq(MapPlane.hex_at(GlobeFacing.spot_facing(turn)), id, "hex %d" % id)


func test_a_drag_turns_around_the_axis_and_tips_no_further_than_a_pole() -> void:
	var turn := GlobeFacing.dragged(Vector2.ZERO, 0.5, 10.0)
	assert_true(turn.is_equal_approx(Vector2(0.5, GlobeFacing.PITCH_LIMIT)), str(turn))
	turn = GlobeFacing.dragged(turn, 0.0, -20.0)
	assert_true(is_equal_approx(turn.y, -GlobeFacing.PITCH_LIMIT), str(turn))
