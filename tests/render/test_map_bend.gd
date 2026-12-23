extends "res://tests/test_case.gd"

const MapBend := preload("res://src/render/map_bend.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const GlobeFacing := preload("res://src/render/globe_facing.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## The board's size and the hex radius in px at the far zoom, made up for the test.
const BOARD := Vector2(720, 1280)
const RADIUS := 20.0


func test_with_no_bend_a_point_stays() -> void:
	var bend := _bend(0.0, _equator())
	for point: Vector2 in [Vector2.ZERO, Vector2(13, 900), BOARD]:
		assert_eq(bend.bent(point), point)
		assert_true(bend.shows(point), "%s shows" % point)


func test_rolled_up_the_middle_stays() -> void:
	var bend := _bend(1.0, _equator())
	assert_true(bend.bent(BOARD / 2.0).distance_to(BOARD / 2.0) < 0.001, "the middle stays")
	assert_true(is_equal_approx(bend.facing(BOARD / 2.0), 1.0), "and faces the player")


func test_rolled_up_a_quarter_of_the_way_round_lies_on_the_rim() -> void:
	var bend := _bend(1.0, _equator())
	var quarter := BOARD / 2.0 + Vector2(MapPlane.map_width() / 4.0 * RADIUS, 0)
	var rim := bend.bent(quarter).distance_to(BOARD / 2.0)
	assert_true(absf(rim - bend.scale.x) < 0.5, "on the rim: %s of %s" % [rim, bend.scale.x])
	assert_true(absf(bend.facing(quarter)) < 0.001, "edge on")


func test_rolled_up_the_far_side_does_not_face_the_player() -> void:
	var bend := _bend(1.0, _equator())
	var far := BOARD / 2.0 + Vector2(MapPlane.map_width() * 0.45 * RADIUS, 0)
	assert_true(bend.facing(far) < 0.0, "behind the ball")
	assert_true(not bend.shows(far), "hidden")
	var again := BOARD / 2.0 + Vector2(MapPlane.map_width() * 0.6 * RADIUS, 0)
	assert_true(not bend.shows(again), "the map shows only once")


func test_rolled_up_on_the_equator_the_ball_is_the_globe() -> void:
	_assert_ball_is_globe(_equator())


func test_rolled_up_near_a_pole_the_ball_is_the_globe() -> void:
	_assert_ball_is_globe(Vector2(MapPlane.map_width() * 0.3, MapPlane.POLE_Y + 2.0))


## Every hex around middle, a map point, lies where GlobeFacing turns it on a globe of the
## ball's size facing middle, within 1 px, and faces the player as it does there.
func _assert_ball_is_globe(middle: Vector2) -> void:
	var bend := _bend(1.0, middle)
	var basis := GlobeFacing.basis(GlobeFacing.turn_toward(middle))
	var width := MapPlane.map_width()
	var checked := 0
	for id: int in RegionMap.columns * RegionMap.rows:
		var spot := MapPlane.hex_center(id)
		spot.x += roundf((middle.x - spot.x) / width) * width
		var on_globe := basis * _globe_point(spot)
		var flat := BOARD / 2.0 + (spot - middle) * RADIUS
		if on_globe.z > 0.05:
			var seen := BOARD / 2.0 + Vector2(on_globe.x, -on_globe.y) * bend.scale.x
			var off := bend.bent(flat).distance_to(seen)
			assert_true(off < 1.0, "hex %d is %s px off" % [id, off])
			checked += 1
		if absf(on_globe.z) > 0.05:
			assert_eq(
				bend.facing(flat) > 0.0, on_globe.z > 0.0, "hex %d faces as on the globe" % id
			)
	assert_true(checked > 20, "checked %d hexes" % checked)


## The map point on the globe's sphere, as planet_globe.gdshader maps the map onto it.
func _globe_point(spot: Vector2) -> Vector3:
	var around := (spot.x / MapPlane.map_width() - 0.5) * TAU
	var down := (spot.y - MapPlane.POLE_Y) / MapPlane.sheet_height() * PI
	return Vector3(sin(down) * sin(around), cos(down), sin(down) * cos(around))


func _equator() -> Vector2:
	return Vector2(MapPlane.map_width() * 0.5, MapPlane.POLE_Y + MapPlane.sheet_height() / 2.0)


## The bend a board of BOARD shows at RADIUS with middle, a map point, in its middle.
func _bend(amount: float, middle: Vector2) -> MapBend:
	var bend := MapBend.new()
	bend.amount = amount
	bend.middle = BOARD / 2.0
	bend.scale = Vector2(MapPlane.map_width() / TAU, MapPlane.sheet_height() / PI) * RADIUS
	bend.theta = (middle.y - MapPlane.POLE_Y) / MapPlane.sheet_height() * PI
	return bend
