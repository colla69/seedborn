## The skins of the parts of the animal that have no answer to look like: Mirror Hide, a
## pale silver skin with three bright bands around the trunk. Woolly Coat, Ever Fur and
## Spiked Shell draw as the answers Winter Down, Deep Down and Thorn Shell (see
## CreatureBuild.DRAWN_AS_ANSWER).
##
##   sculpt.skin = VolumePartSkins.skin_colour(sculpt, paint["skin"])
##   VolumePartSkins.add_skins(sculpt)
extends RefCounted

const VolumeSculpt := preload("res://src/render/volume_sculpt.gd")

const MIRROR_HIDE := "mirror_hide"
const SILVER := Color("c4ccd6")
const BAND := Color("fbfdff")
## Where the bands sit along the trunk, from its back end to its front end.
const BAND_PLACES: Array[float] = [0.22, 0.5, 0.78]
const BAND_WIDTH := 0.055
## How far a band stands out of the skin.
const BAND_RISE := 0.035


## The colour of the skin: silver when Mirror Hide is the last skin held that colours it.
static func skin_colour(s: VolumeSculpt, skin: Color) -> Color:
	return SILVER if mirror_shows(s) else skin


## Whether Mirror Hide gives the skin its colour, over a coat held before it.
static func mirror_shows(s: VolumeSculpt) -> bool:
	return s.last_skin == MIRROR_HIDE


static func add_skins(s: VolumeSculpt) -> void:
	if not s.has(MIRROR_HIDE):
		return
	if s.is_round:
		_add_round_bands(s)
		return
	var trunk := _trunk(s)
	var from: Vector3 = trunk[0]
	var to: Vector3 = trunk[1]
	var angle := atan2(to.y - from.y, to.x - from.x)
	for place: float in BAND_PLACES:
		var radius := lerpf(trunk[2], trunk[3], place) + BAND_RISE
		s.ellipsoid(
			from.lerp(to, place),
			Vector3(BAND_WIDTH, radius, radius),
			BAND,
			0.01,
			VolumeSculpt.METAL,
			angle
		)


## The trunk of a walker or a coil as [back end, front end, radius there, radius here],
## with room for the belly under it.
static func _trunk(s: VolumeSculpt) -> Array:
	if s.stands and s.rise > 1:
		return [Vector3(-0.04, 0.98, 0), Vector3(0.02, 1.5, 0), 0.3, 0.34]
	if s.stands:
		return [Vector3(-0.42, 0.68, 0), Vector3(0.28, 1.08, 0), 0.3, 0.38]
	var thick := 0.3 if s.is_lean else 0.38
	return [Vector3(-0.4, s.y(0.7), 0), Vector3(0.3, s.y(0.76), 0), thick, thick]


## Three rings around the round trunk of a star or a bell, upright across it.
static func _add_round_bands(s: VolumeSculpt) -> void:
	var r := VolumeSculpt.BODY_RADIUS
	var radii := Vector3(r, r * 0.93, r)
	if s.is_bell:
		radii = Vector3(r * 1.12, r * 1.05, r * 1.12)
	elif s.is_lean:
		radii = Vector3(0.42, 0.4, 0.42)
	for place: float in BAND_PLACES:
		var x := (place - 0.5) * radii.x * 1.1
		var left := sqrt(1.0 - pow(x / radii.x, 2))
		s.ellipsoid(
			Vector3(x, s.centre_y, 0),
			Vector3(BAND_WIDTH, radii.y * left + BAND_RISE, radii.z * left + BAND_RISE),
			BAND,
			0.01,
			VolumeSculpt.METAL
		)
